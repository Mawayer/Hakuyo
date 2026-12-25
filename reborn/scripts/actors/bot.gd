class_name Bot
extends Fighter
## An adventurer the game itself plays. Fights, dodges, heals, follows and chats like a companion; the plate over
## the head always says so (AI).

var place := ""             ## "" follows the player; else the camp or spot it keeps to
var post := Vector3.ZERO
var skill_level := 0.7
var _think := 0.0
var _stuck := 0.0
var _last := Vector3.ZERO
var _act_in := 0.0
var _seen := {}
var _idle := 0.0
var _rise := 0.0
var _side := 1.0
var _tier := 0


func enlist(who: String, what: String, lvl: int, gear_tier: int, at: Vector3) -> void:
	team = 0
	level = lvl
	quiet = true
	share = 0.34
	_side = [-1.0, 1.0].pick_random()
	calling = what
	_outfit(gear_tier)
	become(what)
	title = who
	post = at
	global_position = at
	face(Vector3(randfn(0, 1), 0, randfn(0, 1)), true)
	spirit = randf_range(0, 80)


func _outfit(gear_tier: int) -> void:
	_tier = gear_tier
	for s: String in Data.SLOTS:
		if s in ["weapon", "armor"] or randf() < 0.75:
			worn[s] = Data.make_item(calling, s, clampi(gear_tier * 10 + randi_range(1, 8), 1, 50), clampi(randi_range(0, 1 + gear_tier), 0, 4))


## A higher level, and gear to match.
func grow(lvl: int) -> void:
	level = lvl
	var tier := clampi(lvl / 3, 0, 4)
	if tier > _tier:
		_outfit(tier)
		dress()
	count_stats()
	hp = max_hp


func step(delta: float) -> void:
	if not alive:
		_rise += delta
		rig.tick(delta)
		if _rise > 9.0:
			rise(0.6)
		return
	think(delta)
	super(delta)


func rise(part: float) -> void:
	alive = true
	_rise = 0.0
	hp = max_hp * part
	rig.current = ""
	untouchable = 1.5
	G.fx.beam(global_position, 0.8, 6.0, Color("8ff0c4"), 0.9)


func think(delta: float) -> void:
	_think -= delta
	_act_in -= delta
	hold_jump = false
	var h: Fighter = G.hero
	var follows := place == "" and h != null
	var centre := h.global_position if follows else post
	if _think <= 0.0:
		_think = randf_range(0.25, 0.45)
		_pick(centre, 15.0 if follows else 24.0, h if follows else null)
	# out of the red
	var danger: Dictionary = G.game.danger(global_position, 0.6)
	if not danger.is_empty():
		if not _seen.has(danger.id):
			_seen[danger.id] = randf() < skill_level
			if _seen.size() > 40:
				_seen.clear()
		if _seen.get(danger.id, false):
			want = danger.out
			if danger.left < 0.30 and dash_t <= 0.0 and randf() < 0.3:
				dodge()
			return
	if G.game.ripple_near(global_position) and grounded and randf() < skill_level * 0.5:
		jump()
	if target:
		_fight()
	elif follows:
		_follow(h, delta)
	else:
		_loiter(delta)
	# never off the edge on foot
	if want.length() > 0.1 and grounded:
		var p := global_position + want.normalized() * 2.2
		if G.world.floor_at(p.x, global_position.y, p.z, 1.0).x < global_position.y - 5.0:
			want = Vector3.ZERO
		if global_position.distance_to(_last) < 0.02:
			_stuck += delta
			if _stuck > 0.5:
				_stuck = 0.0
				jump()
		else:
			_stuck = 0.0
		_last = global_position


func _pick(centre: Vector3, within: float, h: Fighter) -> void:
	if h and h.target and h.fighting() and h.target.global_position.distance_to(centre) < 26.0:
		target = h.target
		return
	var best: Actor = null
	var bd := within
	for m: Mob in G.game.mobs:
		if not m.alive or (h and m.state == "rest"):
			continue
		var d := m.global_position.distance_to(centre) + 0.4 * m.global_position.distance_to(global_position)
		if d < bd and absf(m.global_position.y - global_position.y) < 8.0:
			bd = d
			best = m
	target = best


func _fight() -> void:
	var d := flat_to(target.global_position)
	var gap := d.length() - target.radius
	aim = d.normalized()
	var reach: float = Data.CALLINGS[calling].range
	want = Vector3.ZERO
	if gap > reach:
		want = aim
	elif calling == "caller" and gap < 6.0:
		want = -aim
	elif act.is_empty() or act.name == "strike":
		want = aim.rotated(Vector3.UP, PI / 2 * _side) * 0.35
		if randf() < 0.01:
			_side = -_side
	if absf(target.global_position.y - global_position.y) > 9.0:
		target = null
		return
	if _act_in > 0.0 or busy():
		return
	if gap < reach + 1.6:
		_act_in = randf_range(0.05, 0.30)
		var many := 0
		for m: Mob in G.game.mobs:
			if m.alive and m.global_position.distance_to(global_position) < 7.0:
				many += 1
		if calling == "caller" and cool.e <= 0.0:
			for p: Fighter in G.game.people:
				if p.alive and p.hp < p.max_hp * 0.6 and p.global_position.distance_to(global_position) < 13.0:
					skill("e")
					if p == G.hero:
						G.game.say(self, "low")
					return
		elif calling == "guardian" and cool.e <= 0.0 and many > 0:
			skill("e")
			return
		if spirit >= 100.0 and (many > 3 or (target as Mob).big()):
			skill("r")
		elif cool.q <= 0.0 and (many > 1 or (target as Mob).big()) and randf() < 0.5:
			skill("q")
		elif calling != "caller" and cool.e <= 0.0 and randf() < 0.3:
			skill("e")
		elif calling != "guardian" and charges.special > 0 and randf() < 0.12:
			special()
		else:
			strike()


func _follow(h: Fighter, _delta: float) -> void:
	var slot := Vector3(3.6 * _side, 0, -0.4).rotated(Vector3.UP, h.yaw)
	var goal := h.global_position + slot
	var d := flat_to(goal)
	var high := h.global_position.y - global_position.y
	want = Vector3.ZERO
	aim = d.normalized() if d.length() > 0.1 else aim
	var far := d.length()
	if zip.is_empty() and h.grounded and h.zip.is_empty() and (far > 26.0 or absf(high) > 7.0):
		var p: Vector3 = G.game.on_ground(goal, h.global_position.y)
		if p.y < h.global_position.y - 6.0:
			p = h.global_position
		ride(p + Vector3(0, 0.4, 0), clampf(far / 30.0, 0.5, 1.6))
		return
	if far > 2.2 or (far > 0.8 and h.speed_now > 1.0):
		want = d.normalized() * clampf(far / 2.0, 0.45, 1.0)
		run_time = maxf(run_time, 0.6) if h.speed_now > 10.0 or far > 8.0 else run_time
	if not grounded and not h.grounded:
		hold_jump = true
	if grounded and not h.grounded and high > 1.5 and randf() < 0.05:
		jump()


func _loiter(delta: float) -> void:
	_idle -= delta
	var d := flat_to(post)
	if _idle <= 0.0:
		_idle = randf_range(3.0, 9.0)
		want = Vector3.ZERO
		if randf() < 0.5:
			var a := randf() * TAU
			want = Vector3(cos(a), 0, sin(a)) * 0.25
			if d.length() > 6.0:
				want = d.normalized() * 0.6
		elif randf() < 0.35:
			jump()
	if want.length() > 0.1 and d.length() > 9.0:
		want = d.normalized() * 0.5


func parried(by: Actor) -> void:
	super(by)


func died(by: Actor) -> void:
	super(by)
	_rise = 0.0
