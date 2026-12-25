class_name Hero
extends Fighter
## The player. Reads the keys, picks who he is aiming at, and keeps what he owns.

var bag: Array = []
var gold := 0
var xp := 0.0
var looks := {}               ## cosmetics on top of the gear
var locked: Actor             ## held with Tab
var steer := true             ## false while a window is open or a scene plays
var auto := {}                ## a script plays (checks, film): {want, aim, press: []}
var combo := 0
var combo_until := 0.0
var potion := 0.0
var fallen := 0.0
var _hold := 0.0
var _regen := 0.0
var _slip := 0.0


func begin(what: String, lvl: int) -> void:
	team = 0
	level = lvl
	become(what)
	title = "You"


func step(delta: float) -> void:
	potion = maxf(potion - delta, 0.0)
	if not alive:
		fallen += delta
		rig.tick(delta)
		vel.x = 0.0
		vel.z = 0.0
		carry(delta)
		return
	_read(delta)
	_aim()
	super(delta)
	if age > combo_until:
		combo = 0
	if not fighting():
		_regen += delta
		if _regen > 0.5:
			_regen = 0.0
			heal(max_hp * 0.02)
	if grounded and speed_now > 2.0 and act.is_empty():
		_hold += delta * speed_now
		if _hold > 4.2:
			_hold = 0.0
			Snd.play("footstep_0%d" % randi_range(1, 3), global_position, -15.0, randf_range(0.95, 1.15))


func _read(_delta: float) -> void:
	if not auto.is_empty():
		want = auto.get("want", Vector3.ZERO)
		hold_jump = auto.get("glide", false)
		for k: String in auto.get("press", []):
			_press(k)
		auto["press"] = []
		if calling == "guardian":
			guard(auto.get("guard", false))
		return
	want = Vector3.ZERO
	hold_jump = false
	if not steer:
		return
	var v := Input.get_vector("left", "right", "ahead", "back")
	if v.length() > 0.1:
		want = Vector3(v.x, 0, v.y).rotated(Vector3.UP, G.cam.yaw).limit_length(1.0)
	hold_jump = Input.is_action_pressed("jump")
	if Input.is_action_pressed("strike") and G.cam.caught:
		if act.is_empty() or (act.name == "strike" and act.t > act.free * 0.55):
			_press("strike")
	if calling == "guardian":
		var on := Input.is_action_pressed("special") and G.cam.caught
		if on != guarding:
			guard(on)


func press(k: String) -> void:
	if alive and steer and zip.is_empty():
		_press(k)


func _press(k: String) -> void:
	match k:
		"strike": strike()
		"special": special()
		"dash": dodge()
		"jump": jump()
		"q", "e", "r":
			if skill(k):
				if k == "r":
					G.cam.kick = 1.0
			elif not known.get(k, false):
				G.note.emit("Unlocks at level %d" % {"q": 2, "e": 3, "r": 4}[k], Color("d8cfe6"))
		"potion": drink()


func drink() -> void:
	if potion > 0.0 or hp >= max_hp:
		return
	potion = 18.0
	heal(max_hp * 0.4)
	G.fx.petals(middle(), Color("8ff0c4"), 16, 4.0)
	G.fx.beam(global_position, 0.8, 4.0, Color("8ff0c4"), 0.6)
	G.hud.number(middle() + Vector3(0, 0.8, 0), "+%d" % int(max_hp * 0.4), Color("8ff0c4"), 1.0)
	Snd.play("shiori_heal", global_position, -4.0, 1.2)


## Aims where the camera looks; the foe nearest that line, and near, is the one struck.
func _aim() -> void:
	var look: Vector3 = auto.get("aim", Vector3.ZERO) if not auto.is_empty() else G.cam.ahead()
	if look == Vector3.ZERO:
		look = dir()
	if locked and (not is_instance_valid(locked) or not locked.alive or locked.global_position.distance_to(global_position) > 42.0):
		locked = null
	var steered := want.normalized() if want.length() > 0.3 and calling != "caller" else look
	var best: Actor = locked
	if best == null:
		var most := -INF
		var reach := 24.0 if calling == "caller" else 13.0
		for m: Mob in G.game.mobs:
			if not m.alive:
				continue
			var d := m.global_position - global_position
			var h := absf(d.y)
			d.y = 0.0
			var l := maxf(d.length() - m.radius, 0.1)
			if l > reach or h > 9.0 + m.tall:
				continue
			var dn := d.normalized()
			var facing_it := dn.dot(look) * 0.6 + dn.dot(steered) * 0.6
			if facing_it < 0.1 and l > 3.5:
				continue
			var s := facing_it * 5.0 - l * (0.24 if calling == "caller" else 0.5) + (1.0 if m == target else 0.0)
			if s > most:
				most = s
				best = m
	target = best
	aim = look if target == null or calling == "caller" and target == null else flat_to(target.global_position).normalized()
	if target == null and want.length() > 0.3 and calling != "caller":
		aim = want.normalized()
	if guarding:
		aim = look


func toggle_lock() -> void:
	if locked:
		locked = null
	else:
		locked = target


func struck(m: Actor, amount: float, blow: Dictionary, spot: Vector3, _before: float) -> void:
	combo += 1
	combo_until = age + 3.0
	G.hud.damage(spot + Vector3(randfn(0, 0.35), 0.4 + randfn(0, 0.2), randfn(0, 0.35)), amount, blow.crit, blow.heavy)
	Snd.play(("hit_crit_0%d" if blow.crit else "hit_0%d") % randi_range(1, 3), spot, -2.0 if blow.heavy or blow.crit else -6.0, randf_range(0.92, 1.1))
	if blow.heavy or blow.crit:
		m.freeze = maxf(m.freeze, 0.07)
		G.fx.quake(0.10)


func slipped() -> void:
	if age < _slip:
		return
	_slip = age + 1.2
	spirit = minf(spirit + 10.0, 100.0)
	G.game.bend(0.28, 0.55)
	G.hud.number(middle() + Vector3(0, 0.9, 0), "PERFECT", Color("bfe9ff"), 1.3)
	G.fx.ring(middle(), Color("bfe9ff"), 1.0, 0.4, 2.6)
	Snd.play("lantern_catch", global_position, 0.0, 1.3)
	cool.q = maxf(cool.q - 2.0, 0.0)
	cool.e = maxf(cool.e - 2.0, 0.0)


func parried(by: Actor) -> void:
	super(by)
	G.game.bend(0.25, 0.35)
	G.fx.quake(0.35)
	G.hud.number(middle() + Vector3(0, 0.9, 0), "PARRY", Color("ffe08a"), 1.3)


func hurt(by: Actor, blow: Dictionary) -> float:
	var done := super(by, blow)
	if done > 0.0:
		G.hud.damage_taken(middle(), done, done / max_hp)
		G.fx.quake(clampf(done / max_hp * 3.0, 0.15, 0.7))
		Snd.play("hurt_0%d" % randi_range(1, 2), global_position, -3.0)
	return done


func died(by: Actor) -> void:
	super(by)
	fallen = 0.0
	Snd.play("hero_death", global_position)
	G.game.hero_fell()


func blown() -> void:
	G.hud.number(global_position + Vector3(0, 3, 0), "The wind throws you back", Color.WHITE, 1.0)
	Snd.play("dash_02", global_position, 0.0, 0.7)


func left_ground() -> void:
	super()


func gain(amount: float) -> void:
	xp += amount
	while level < 60 and xp >= Data.need(level):
		xp -= Data.need(level)
		level += 1
		count_stats()
		hp = max_hp
		G.game.level_up()


func put_on(it: Dictionary) -> void:
	var was: Dictionary = worn.get(it.slot, {})
	bag.erase(it)
	if not was.is_empty():
		bag.append(was)
	it.new = false
	worn[it.slot] = it
	dress(looks)
	count_stats()
	Snd.play("weapon_awaken", global_position, -8.0, 1.3)
	G.fx.petals(middle(), Data.RARITY_COLOUR[it.rarity], 14, 3.5)


func take_off(slot: String) -> void:
	if worn.has(slot):
		bag.append(worn[slot])
		worn.erase(slot)
		dress(looks)
		count_stats()
