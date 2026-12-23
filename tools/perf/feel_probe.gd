extends SceneTree
## Every skill's real timings, damage, freeze and camera feedback, on one standing target in the arena.
##   godot --path . -s tools/perf/feel_probe.gd -- --role=2|3 --out=<csv>   (2 Guardian, 3 Duelist)
## Times are seconds after the key press. "real" includes hit-stop, "game" does not.
## "feel" lists each hit: L(ight), H(eavy), E(xplosive) or -, then its freeze (ms), the camera's push (pixels
## of a 1080-line screen) and its zoom (%). feel_ok says whether all of them are in the plan's ranges (A2).

const TESTS := {
	2: [["thrust_combo", "attack", 0.95], ["shieldquake_slow", "crescent", 1.0], ["shieldquake_after_combo", "combo+crescent", 0.95],
		["breakthrough", "counter", 2.2], ["shieldquake_after_e", "counter+crescent", 2.2], ["roar", "skill_r", 1.4], ["shield_bash", "shield_bash", 1.1]],
	3: [["blade_combo", "attack", 0.85], ["flurry_slow", "crescent", 1.0], ["flurry_after_combo", "combo+crescent", 0.85],
		["passing_cut", "counter", 2.2], ["flurry_after_e", "counter+crescent", 2.2], ["blade_spiral", "skill_r", 1.0], ["leaping_slash", "leaping_slash", 1.0]],
}
var hero: Node3D
var foe: Node3D
var rig: Node
var game: Node
var hits := []
var t0 := 0
var gt := 0.0
var freeze := 0.0
var freeze_max := 0.0
var _fr := 0.0
var shake_px := 0.0
var trauma := 0.0
var punch := 0.0
var _last := 0
var on := false
var feel := []  # [strength, freeze ms, px, zoom %] of each hit
## Freeze, push and zoom of each strength. A late or early frame may move a freeze by FRAME. The combos'
## light hits keep their own freeze, up to a heavy one's.
const RANGES := {1: [33.0, 60.0, 3.0, 4.0, 0.0], 2: [67.0, 100.0, 8.0, 10.0, 3.5], 3: [110.0, 120.0, 16.0, 20.0, 5.0]}
const FRAME := 8.0
var combo_now := false

func _initialize() -> void:
	_run.call_deferred()

func _arg(p: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(p): return a.trim_prefix(p)
	return d

func _run() -> void:
	var role := int(_arg("--role=", "2"))
	var out := FileAccess.open(_arg("--out=", "user://feel.csv"), FileAccess.WRITE)
	out.store_line("move,ots,hits,first_hit_real,last_hit_real,first_hit_game,end_real,end_game,damage,dps_game,freeze_total_ms,freeze_longest_ms,shake_px,trauma,zoom_pct,hit_times,feel,feel_ok")
	game = root.get_node("Game")
	game.automated = true
	game.start_class = role
	game.mouse_facing = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40: await physics_frame
	hero = get_first_node_in_group("hero")
	foe = get_first_node_in_group("enemy")
	rig = get_first_node_in_group("camera_rig")
	hero.god_mode = true
	hero.crit_rate = 0.0
	foe.passive = true
	foe.max_hp = 1e9
	foe.damaged.connect(_hit)
	process_frame.connect(_frame)
	for ots in [false, true]:
		rig.set_mode(1 if ots else 0, false)
		for test: Array in TESTS[role]:
			await _one(test, ots, out)
	out.close()
	quit()

func _hit(h: Variant) -> void:
	if on:
		hits.append([(Time.get_ticks_usec() - t0) / 1e6, gt, h.damage, h.is_crit])
		feel.append([h.strength, 0.0, 0.0, 0.0])

func _in_range(f: Array) -> bool:
	if f[0] == 0: return f[1] == 0.0
	var r: Array = RANGES[f[0]]
	var most: float = RANGES[2][1] if combo_now else r[1]
	return f[1] >= r[0] - FRAME and f[1] <= most + FRAME and f[2] >= r[2] and f[2] <= r[3] and absf(f[3] - r[4]) < 0.5

func _frame() -> void:
	var now := Time.get_ticks_usec()
	var dt := (now - _last) / 1000.0
	_last = now
	if not on: return
	if Engine.time_scale < 0.5:
		freeze += dt
		_fr += dt
		freeze_max = maxf(freeze_max, _fr)
	else: _fr = 0.0
	var cam: Camera3D = rig.camera
	# measured at the foe's chest, from the lens as it stands (the offset moves it sideways only)
	var depth := (foe.global_position + Vector3.UP * 0.55 - cam.global_position).dot(-cam.global_basis.z)
	var px := 1080.0 / cam.size if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else 1080.0 / (2.0 * tan(deg_to_rad(cam.fov) * 0.5) * maxf(depth, 0.1))
	var moved := Vector2(cam.h_offset, cam.v_offset).length() * px
	shake_px = maxf(shake_px, moved)
	if feel:
		if Engine.time_scale < 0.5: feel[-1][1] += dt
		feel[-1][2] = maxf(feel[-1][2], moved)
		feel[-1][3] = maxf(feel[-1][3], rig._zoom * 100.0)
	trauma = maxf(trauma, rig.trauma)
	punch = maxf(punch, rig._punch)

func _one(test: Array, ots: bool, out: FileAccess) -> void:
	combo_now = test[1] == "attack"
	for a in ["attack", "crescent", "counter", "skill_r", "shield_bash", "leaping_slash", "block"]: Input.action_release(a)
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.reset_physics_interpolation()
	foe.hp = 1e9
	foe.set_physics_process(false)
	foe.global_position = Vector3(0, 0, -float(test[2]))
	foe.reset_physics_interpolation()
	hero.aim_override_on = true
	hero.aim_override = Vector3(0, 0, -6)
	if ots: rig.ots_yaw = 0.0
	for v in ["rush_cd", "crescent_cd", "r_cd", "bash_cd", "leap_cd", "roar_cd", "counter_cd", "aegis_cd", "slam_cd"]:
		if v in hero: hero.set(v, 0.0)
	if hero.reserve: hero.reserve.mp = 999.0
	hero._q_window = 0.0
	hero._bash_window = 1.0 if test[1] == "shield_bash" else 0.0
	for i in 90: await physics_frame
	feel.clear(); hits.clear(); gt = 0.0; freeze = 0.0; freeze_max = 0.0; _fr = 0.0; shake_px = 0.0; trauma = 0.0; punch = 0.0
	hero._bash_window = 1.0 if test[1] == "shield_bash" else 0.0
	var steps: PackedStringArray = String(test[1]).split("+")
	var first := "attack" if steps[0] in ["combo", "attack"] else steps[0]
	var chain := steps[1] if steps.size() > 1 else ""
	var left_move := false
	var second_at := -1.0
	var second_real := 0.0
	var move := int(hero.State.MOVE)
	t0 = Time.get_ticks_usec(); on = true
	var down := ""
	for i in 700:
		if down != "": Input.action_release(down); down = ""
		var want := ""
		if first == "attack":
			if int(hero.state) != int(hero.State.ATTACK) and not left_move: want = "attack"
			elif int(hero.state) == int(hero.State.ATTACK) and int(hero.combo_index) < 2: want = "attack"
			elif chain != "" and second_at < 0.0: want = chain
		else:
			if not left_move: want = first
			elif chain != "" and second_at < 0.0 and hits.size() > 0: want = chain
		if want != "" and i % 2 == 0:
			Input.action_press(want); down = want
		await physics_frame
		gt += Engine.time_scale / Engine.physics_ticks_per_second
		if int(hero.state) != move: left_move = true
		if chain != "" and second_at < 0.0 and int(hero.state) in [int(hero.State.CROSS), int(hero.State.COUNTER)]:
			second_at = gt; second_real = (Time.get_ticks_usec() - t0) / 1e6
			hits.clear()  # only the finisher's own hits
			feel.clear()
		if left_move and int(hero.state) == move: break
	var end_real := (Time.get_ticks_usec() - t0) / 1e6
	var end_game := gt
	for i in 20: await physics_frame
	on = false
	if down != "": Input.action_release(down)
	var from_g := maxf(second_at, 0.0)
	var dmg := 0.0
	var times := []
	for h in hits:
		dmg += h[2]
		times.append("%.2f:%d%s" % [h[1] - from_g, int(h[2]), "!" if h[3] else ""])
	var span := end_game - from_g
	var row := [test[0], ots, hits.size(), "%.3f" % (hits[0][0] - second_real if hits else -1.0), "%.3f" % (hits[-1][0] - second_real if hits else -1.0),
		"%.3f" % (hits[0][1] - from_g if hits else -1.0), "%.3f" % (end_real - second_real), "%.3f" % span, "%.0f" % dmg, "%.1f" % (dmg / maxf(span, 0.01)),
		"%.0f" % freeze, "%.0f" % freeze_max, "%.1f" % shake_px, "%.2f" % trauma, "%.1f" % (punch * 100.0), " ".join(times),
		" ".join(feel.map(func(f: Array) -> String: return "%s:%.0f/%.1f/%.1f" % ["-LHE"[f[0]], f[1], f[2], f[3]])), feel.all(_in_range)]
	var line := ",".join(row.map(func(v: Variant) -> String: return str(v)))
	out.store_line(line)
	print("[feel] " + line)
