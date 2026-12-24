extends Node
## How long Tide Cave takes: a bot plays it from the landing to the Warden's last blow, with real key presses, at level 4
## in the first gear. Not part of the autotests:
##   tools/godot.ps1 --headless --fixed-fps 60 res://scenes/sea_gate.tscn '--' --cave-run
## Options: --cave-class=guardian|duelist, --cave-pace=quick|careful, --cave-level=easy|medium|hard, --cave-from=<room>, --cave-to=<room>,
## --cave-seed=<n>. --cave-perf in a window (no --headless, no --fixed-fps; --tera-cam for the other camera) also says how
## long the cave took to make and, for each room, the frames, draws and triangles, with VSync off.
## "quick" acts the moment it can and never stops. "careful" is a person's first visit: he is slower to answer, waits
## for the swing and then strikes back, looks round in every new room and gets his breath after each pack. He goes in
## for 2 s and keeps clear for 2.4, the 45% of the time on the enemy that the design counts with.
## In the Warden's room he is filled up instead of dying, as a death starts that fight again: the bars lost there tell
## how hard it was. Hit-stop is not counted (it keeps real time, which hardly passes in a headless run).

const PACES := {
	"quick": {"react": 0.12, "gap": 0.05, "look": 0.0, "rest": 0.0, "skill": 0.0, "dodge": 0.55, "press": 1.0, "ease": 0.0},
	"careful": {"react": 0.35, "gap": 0.45, "look": 6.0, "rest": 5.0, "skill": 1.2, "dodge": 0.75, "press": 2.0, "ease": 2.4},
}
const LIMIT := 420.0  ## s in one room without a change: he is stuck
const FALLS_MOST := 8
const RISE := 6.0  ## s for the card, the loading and getting up

var gate: SeaGate
var hero: Hero
var rig: Node3D
var pace := {}
var t := 0.0
var _wait := 0.0
var _think := 0.0
var _skill_wait := 0.0
var _beat := 0.0  ## where he is between going in and keeping clear
var _answer := {}  ## what he does about each wind-up
var _down: Array[StringName] = []
var _hurt := 0.0
var _hp := 0.0
var _falls := 0
var _stuck := 0.0
var _was := Vector3.ZERO
var _lifts := 0
var _perf := false
var _frames: Array[float] = []  ## ms, in this room
var _draws := 0
var _triangles := 0
var _busiest := ""  ## when and with whom the most was drawn
var _last := 0


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in 30:
		await get_tree().physics_frame
	var classes := _arg("--cave-class=", "guardian,duelist").split(",")
	for p in _arg("--cave-pace=", "quick,careful").split(","):
		for c in classes:
			await _play(c, p, _arg("--cave-level=", "easy"))
	get_tree().quit()


func _process(_dt: float) -> void:
	if not _perf:
		return
	var now := Time.get_ticks_usec()
	if _last > 0:
		_frames.append((now - _last) / 1000.0)
		if _frames[-1] > 100.0 and is_instance_valid(gate):
			_tell("slow: %.0f ms at t %.1f in room %d, %d foes, state %d, scripts %.0f, physics %.0f ms" % [_frames[-1], t, gate.cave.here, _foes().size(), hero.state,
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	_last = now
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if draws > _draws and is_instance_valid(gate):
		var there := gate.cave.find_children("*", "Monster", true, false).filter(func(m: Monster) -> bool: return m.is_visible_in_tree())
		_busiest = "at %.0f s: %s" % [t, there.map(func(m: Monster) -> String: return "%s%s" % [m.archetype, " (down)" if m.state == Monster.State.DEAD else ""])]
	_draws = maxi(_draws, draws)
	_triangles = maxi(_triangles, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


func _tell_perf(room: int) -> void:
	if not _perf or _frames.is_empty():
		return
	_frames.sort()
	var sum := 0.0
	for ms in _frames:
		sum += ms
	_tell("R%d %s: %.0f FPS, 1%% low %.0f, slowest frames %s ms, up to %d draws (%s), %dk triangles" % [room, "over the shoulder" if rig.is_ots() else "isometric", 1000.0 * _frames.size() / sum,
			1000.0 / _frames[int(_frames.size() * 0.99)], _frames.slice(-3).map(func(ms: float) -> int: return roundi(ms)), _draws, _busiest, _triangles / 1000])
	_frames.clear()
	_draws = 0
	_triangles = 0
	_last = 0


## As SeaGate does behind its card, which an automated run has none of: every room drawn once in both cameras.
func _prime() -> void:
	get_tree().paused = true
	var mode := 1 if "--tera-cam" in OS.get_cmdline_user_args() else 0
	var at := hero.global_position
	for m: int in [0, 1]:
		rig.set_mode(m, false)
		for i in CaveRooms.GATE:
			var middle := gate.cave.rooms[i].floor.get_center()
			hero.global_position = Vector3(middle.x, 0, middle.y)
			hero.reset_physics_interpolation()
			for k in 2:
				await RenderingServer.frame_post_draw
	hero.global_position = at
	hero.reset_physics_interpolation()
	rig.set_mode(mode, false)
	get_tree().paused = false
	for i in 10:
		await get_tree().physics_frame


func _begin(role: String, level: String) -> void:
	seed(int(_arg("--cave-seed=", "7")))
	Game.story.from_save({})
	Game.story_progress.from_save({})
	Game.story_progress.set_level(4)
	Game.story_bag.from_save({})
	Game.reset_story_gear()
	Game.story_bag.add(&"pot_hp_small", 6)  # about what the quests and camps before it have left him
	Game.story.hero_name = "Naomi"
	Game.story.flags = {"class": role, "in_cave": true, "met_shiori": true}
	for q: String in ["q1", "q2", "q3", "q4"]:
		Game.story_progress.complete_quest(StoryLog.quest(q).id)
	for id: StringName in ([Game.Equipment.PIKE, Game.Equipment.BUCKLER] if role == "guardian" else [Game.Equipment.SWORD]):
		Game.story_gear.grant(id)
	Game.story.start("q5")
	Game.story.flags["cave_cleared"] = int(_arg("--cave-from=", "1")) - 1
	if level != "easy":  # only a cave he has cleared has them
		Game.story.flags["landed"] = true
		Game.story.finish("q5")
		Game.story.flags["cave_difficulty"] = level


func _play(role: String, how: String, level: String) -> void:
	_begin(role, level)
	pace = PACES[how]
	await _open()
	if "--cave-perf" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await _prime()
		_perf = true
	t = 0.0
	_falls = 0
	_lifts = 0
	_hurt = 0.0
	_wait = float(pace.look)
	var exp_was := Game.story_progress.exp_c
	var to := int(_arg("--cave-to=", "7"))
	var room := 0
	var since := 0.0
	var hurt_at := 0.0
	var fell_at := 0
	var fight := 0.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	var since_room := 0.0  ## when anything last changed
	while t - since_room < LIMIT:
		var now := gate.cave.here
		if now > room:  # after a death he crosses the empty rooms again: that is still the room he fell in
			if room > 0:
				_tell("R%d %.0f s (fighting %.0f, %.1f bars lost, %d deaths)" % [room, t - since, fight, (_hurt - hurt_at) / hero.max_hp, _falls - fell_at])
			_tell_perf(room)
			room = now
			since = t
			since_room = t
			hurt_at = _hurt
			fell_at = _falls
			fight = 0.0
			_wait = maxf(_wait, float(pace.look))
			if room > to:
				break
		if gate.boss.kneeling or gate.fell or gate.boss.state == Monster.State.DEAD:
			_tell("R7 %.0f s (fighting %.0f, %.1f bars lost, %d deaths)" % [t - since, fight, (_hurt - hurt_at) / hero.max_hp, _falls - fell_at])
			break
		if not _foes().is_empty():
			fight += dt
		if fmod(t, 60.0) < dt and _arg("--cave-talk=", "") != "":
			var foes := _foes()
			print("[cave] t %.0f room %d at %s, state %d, hp %.0f, %d foes %s" % [t, now, hero.global_position.snapped(Vector3.ONE * 0.1), hero.state, hero.hp, foes.size(),
					[foes[0].name, foes[0].state, foes[0].global_position.snapped(Vector3.ONE * 0.1)] if not foes.is_empty() else ""])
		if hero.state == Hero.State.DEAD:  # as in the game: he wakes at the entry or the shrine and walks back
			_falls += 1
			_let_go()
			if _falls >= FALLS_MOST:
				break
			await _open()
			t += RISE
			since_room = t
			continue
		_tick(dt)
		TimeManager.clear_all()
		await get_tree().physics_frame
		t += dt
	_let_go()
	print("[cave] %s, %s, %s: %.1f min%s, %d deaths, %d EXP, lifted over %d times" % [role, how, level, t / 60.0,
			"" if t - since_room < LIMIT and _falls < FALLS_MOST else " (STUCK in room %d)" % room, _falls, Game.story_progress.exp_c - exp_was, _lifts])


func _open() -> void:
	var from := Time.get_ticks_msec()
	get_tree().change_scene_to_file("res://scenes/sea_gate.tscn")
	for i in 3:
		await get_tree().process_frame
	if "--cave-perf" in OS.get_cmdline_user_args():
		_tell("made in %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	for i in 90:
		await get_tree().physics_frame
	gate = get_tree().current_scene as SeaGate
	hero = gate.hero
	rig = gate.rig
	hero.aim_override_on = true
	_hp = hero.hp
	hero.hp_changed.connect(func(hp: float, _most: float) -> void:
		_hurt += maxf(_hp - hp, 0.0)
		_hp = hp)


func _tell(line: String) -> void:
	print("[cave]    ", line)


func _foes() -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(m: Node) -> bool:
		return m is Monster and m.state != Monster.State.DEAD and not m.docile and gate.cave.room_at(m.global_position) == gate.cave.here)


func _tick(dt: float) -> void:
	for a in _down:
		Input.action_release(a)
	_down.clear()
	if hero.hp < hero.max_hp * 0.45 and hero.potion_cd <= 0.0:
		hero.use_potion()
	if gate.cave.here >= CaveRooms.GATE:
		hero.hp = hero.max_hp
		_hp = hero.hp
	_think -= dt
	_skill_wait -= dt
	var foes := _foes()
	if foes.is_empty():
		Input.action_release(&"block")
		_walk_on(dt)
		return
	_wait = float(pace.rest)
	_stuck = 0.0
	var at := hero.global_position
	foes.sort_custom(func(a: Monster, b: Monster) -> bool: return _worth(a, at) < _worth(b, at))
	var foe: Monster = foes[0]
	var to := CombatMath.flat(foe.global_position - at)
	var dist := to.length() - foe.hit_radius()
	hero.aim_override = foe.global_position
	if _defend(foes, at):
		return
	_beat = fmod(_beat + dt, float(pace.press) + float(pace.ease))
	if _beat > float(pace.press):
		_steer(-to.normalized().rotated(Vector3.UP, 0.8) if dist < 2.4 else to.normalized().rotated(Vector3.UP, PI * 0.5))
		return
	if dist > 0.85:
		_steer(to.normalized())
	else:
		_steer(Vector3.ZERO)
	if _think > 0.0:
		return
	if dist < 5.0 and foe.is_in_combat() and hero.skill_usable(&"quickening") and hero.quickening_cd <= 0.0 and _skill_wait <= 0.0:
		_tap(&"speed_burst")
	elif dist < 1.3:
		_tap(_blow(foes, at))
		_think = float(pace.gap)


## Casters and the summoner first when they are about as near.
func _worth(m: Monster, at: Vector3) -> float:
	return at.distance_to(m.global_position) - (2.5 if m.archetype in [&"caster", &"summoner"] else 0.0)


func _blow(foes: Array, at: Vector3) -> StringName:
	var chain := hero.chain_skill()
	var order: Array = [[&"shield_bash", &"shield_bash"], [&"shieldquake", &"crescent"], [&"breakthrough", &"counter"]] if hero.role == Hero.Role.LANCER \
			else [[&"blade_spiral", &"skill_r"], [&"crystal_flurry", &"crescent"], [&"passing_cut", &"counter"]]
	if hero.role == Hero.Role.LANCER and foes.filter(func(m: Monster) -> bool: return at.distance_to(m.global_position) < 6.0 and m.taunt_time <= 0.0).size() >= 3:
		order.append([&"guardians_roar", &"skill_r"])
	for it: Array in order:
		if hero.skill_usable(it[0]) and hero.skill_cd_left(it[0]) <= 0.0 and (_skill_wait <= 0.0 or chain == it[0]):
			_skill_wait = float(pace.skill)
			return it[1]
	return &"attack"


## Blocks or steps out of a swing that is coming at him; now and then he misses it. True while he is busy with it.
func _defend(foes: Array, at: Vector3) -> bool:
	for m: Monster in foes:
		var id := m.get_instance_id()
		if not m.is_attacking() or at.distance_to(m.global_position) > (4.5 if m is BossBellWarden else 2.6):
			_answer.erase(id)
			continue
		if not _answer.has(id):
			_answer[id] = randf() < float(pace.dodge)
		if not _answer[id] or m.state_time < float(pace.react):
			continue
		hero.aim_override = m.global_position
		if hero.role == Hero.Role.LANCER and hero.skill_usable(&"guard"):
			_steer(Vector3.ZERO)
			Input.action_press(&"block")
			return true
		if m.state == Monster.State.WINDUP and hero.skill_cd_left(&"dash") <= 0.0 and m.state_time > 0.35:
			_steer(CombatMath.flat(at - m.global_position).normalized().rotated(Vector3.UP, 0.9))
			_tap(hero.evade_action())
			_answer[id] = false
			return true
	Input.action_release(&"block")
	return false


## To the way on, over its bridge and into the next room.
func _walk_on(dt: float) -> void:
	if _wait > 0.0:
		_wait -= dt
		_steer(Vector3.ZERO)
		return
	var cave := gate.cave
	var at := hero.global_position
	var goal := Vector3(0, 0, 5.0)
	if cave.here < CaveRooms.GATE:
		var r := cave.rooms[cave.here - 1]
		var x := r.way_on.get_center().x
		var waiting: Array = []
		for pack: Array in r.packs:  # someone who hasn't seen him yet
			waiting.append_array(pack.filter(func(m: Monster) -> bool: return m.state != Monster.State.DEAD and m.is_in_group("enemy")))
		if cave.down < cave.here and cave.here <= CaveRooms.FIGHTS:
			if waiting.is_empty():
				_steer(Vector3.ZERO)
				return
			goal = waiting[0].global_position
		elif absf(at.x - x) > 0.4 and at.z > r.way_on.end.y + 0.8:
			goal = Vector3(x, 0, r.way_on.end.y + 0.8)
		else:
			goal = Vector3(x, 0, r.way_on.position.y - 1.5)
	hero.aim_override = goal
	_steer(CombatMath.flat(goal - at).normalized())
	_stuck = _stuck + dt if at.distance_to(_was) < 0.004 else 0.0
	_was = at
	if _stuck > 2.0:
		_lifts += 1
		_stuck = 0.0
		hero.global_position = at.move_toward(goal, 1.5)
		hero.reset_physics_interpolation()


func _steer(dir: Vector3) -> void:
	var x := dir.dot(rig.walk_right())
	var y := dir.dot(rig.walk_up())
	for it: Array in [[&"move_right", x], [&"move_left", -x], [&"move_up", y], [&"move_down", -y]]:
		if it[1] > 0.05:
			Input.action_press(it[0], minf(it[1], 1.0))
		else:
			Input.action_release(it[0])


func _tap(action: StringName) -> void:
	Input.action_press(action)
	_down.append(action)


func _let_go() -> void:
	_steer(Vector3.ZERO)
	Input.action_release(&"block")
	for a in _down:
		Input.action_release(a)
	_down.clear()
