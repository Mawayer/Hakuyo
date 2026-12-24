extends SceneTree
## What every skill's effect costs, and what it looks like, on three standing targets, in both cameras: in the
## arena, or with --coast=<metres along its road> on Dusk Coast's uneven ground.
##   godot --path . --fixed-fps 60 -s tools/perf/effects_probe.gd -- --role=2|3 --out=<csv> [--shots=<folder>] [--only=<move>] [--every=3] [--coast=40]
## draws counts the effect nodes on screen (skill mesh, ground mark, hit sparks, blade trails, rings, slashes),
## triangles all of theirs, build_us the slowest build of the skill mesh. ok: 4 draws and 4,000 triangles at most.

const TESTS := {
	2: [["thrust_combo", "attack"], ["shieldquake", "crescent"], ["shieldquake_ground", "crescent"], ["breakthrough", "counter"], ["roar", "skill_r"], ["shield_bash", "shield_bash"], ["guard_break", ""]],
	3: [["blade_combo", "attack"], ["crystal_flurry", "crescent"], ["passing_cut", "counter"], ["blade_spiral", "skill_r"], ["leaping_slash", "leaping_slash"]],
}
const MOST_DRAWS := 4
const MOST_TRIANGLES := 4000
var hero: Node3D
var foes: Array[Node3D] = []
var rig: Node
var _coast: Node  # null in the arena
var _from := Vector3.ZERO  # where he stands

func _initialize() -> void:
	_run.call_deferred()

func _arg(p: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(p): return a.trim_prefix(p)
	return d

func _run() -> void:
	var role := int(_arg("--role=", "2"))
	var out := FileAccess.open(_arg("--out=", "user://effects.csv"), FileAccess.WRITE)
	out.store_line("move,ots,draws,triangles,skill_triangles,build_us,all_draws_idle,all_draws_peak,ok")
	var game := root.get_node("Game")
	game.automated = true
	game.start_class = role
	game.mouse_facing = true
	var on_coast := _arg("--coast=", "")
	var place := (load("res://scenes/dusk_coast.tscn" if on_coast != "" else "res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(place)
	for i in 40: await physics_frame
	hero = get_first_node_in_group("hero")
	rig = get_first_node_in_group("camera_rig")
	hero.god_mode = true
	hero.crit_rate = 0.0
	if on_coast != "":
		_coast = place
		var road: Path3D = place.coast.get_node("Island/MainRoad")
		_from = road.to_global(road.curve.sample_baked(float(on_coast)))
		for id: StringName in load("res://scripts/core/skill_catalog.gd").SKILLS: game.skill_unlock_overrides[id] = true
		hero.switch_class(role)
		await place._prime()
	var first := get_first_node_in_group("enemy") as Node3D if _coast == null else null
	for i in 3:
		var foe := first if i == 0 else null
		if foe == null:
			foe = (load("res://scenes/monster.tscn") as PackedScene).instantiate() as Node3D
			hero.get_parent().add_child(foe)
		foes.append(foe)
	for i in 10: await physics_frame
	for f in foes:
		f.passive = true
		f.max_hp = 1e9
	for ots in [false, true]:
		rig.set_mode(1 if ots else 0, false)
		for test: Array in TESTS[role]:
			if _arg("--only=", test[0]) == test[0]: await _one(test, ots, out)
	out.close()
	quit()

func _count(n: Node, tally: Array) -> void:
	var mi := n as GeometryInstance3D
	if mi == null or not mi.is_visible_in_tree(): return
	if mi is MultiMeshInstance3D:
		var mm: MultiMesh = mi.multimesh
		if mm.visible_instance_count == 0: return
		tally[0] += 1
		tally[1] += 2 * (mm.visible_instance_count if mm.visible_instance_count > 0 else mm.instance_count)
		return
	var mesh: Mesh = mi.get("mesh")
	if mesh == null or mesh.get_surface_count() == 0: return
	tally[0] += 1
	var arrays := mesh.surface_get_arrays(0)
	var index: Variant = arrays[Mesh.ARRAY_INDEX]
	tally[1] += (index.size() if index != null and not index.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()) / 3

## A point `off` from where he stands, on the ground.
func _spot(off: Vector3) -> Vector3:
	var p := _from + off
	return _coast.ground.on_floor(p) if _coast else p

func _one(test: Array, ots: bool, out: FileAccess) -> void:
	var fx := root.get_node("Fx")
	for a in ["attack", "crescent", "counter", "skill_r", "shield_bash", "leaping_slash", "block"]: Input.action_release(a)
	hero.global_position = _spot(Vector3.ZERO)
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.reset_physics_interpolation()
	var ahead := 2.4 if test[1] == "counter" else 1.0
	for i in 3:
		foes[i].hp = 1e9
		foes[i].set_physics_process(false)
		foes[i].global_position = _spot(Vector3((i - 1) * 0.75, 0, -ahead + (0.25 if i != 1 else 0.0)))
		foes[i].reset_physics_interpolation()
	hero.aim_override_on = true
	hero.aim_override = _from + Vector3(0, 0, -6)
	if ots: rig.ots_yaw = 0.0
	for v in ["rush_cd", "crescent_cd", "r_cd", "bash_cd", "leap_cd", "counter_cd"]:
		if v in hero: hero.set(v, 0.0)
	if hero.reserve: hero.reserve.mp = 999.0
	hero.guard_broken = false
	hero._q_window = 0.0
	hero.quake_breaks_ground = test[0] == "shieldquake_ground"  # the version kept for an upgrade (D209)
	for i in 130: await physics_frame
	hero._bash_window = 1.0 if test[1] == "shield_bash" else 0.0
	hero._special.peak_triangles = 0
	hero._special.slowest_build = 0
	var idle := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var most := [0, 0]
	var peak := 0
	var left := false
	var shots := _arg("--shots=", "")
	var every := int(_arg("--every=", "3"))
	if test[1] == "": hero._break_guard(Vector3.FORWARD)
	for i in 130:
		if test[1] != "" and not left and i % 2 == 0: Input.action_press(test[1])
		elif test[1] == "attack" and int(hero.combo_index) < 2 and i % 2 == 0: Input.action_press("attack")
		elif test[1] != "": Input.action_release(test[1])
		await process_frame
		if int(hero.state) != int(hero.State.MOVE): left = true
		var tally := [0, 0]
		var nodes := [hero._special, hero._special.mark, fx.hits, hero._blade_trail, hero._left_trail]
		nodes.append_array(fx._slashes)
		nodes.append_array(fx._rings)
		for n: Node in nodes: _count(n, tally)
		most = [maxi(most[0], tally[0]), maxi(most[1], tally[1])]
		peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		if shots != "" and i % every == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var size := img.get_size()
			var at: Vector2 = rig.camera.unproject_position(hero.global_position + Vector3.UP * 0.5 + Vector3(0, 0, -0.6)) * Vector2(size) / root.get_visible_rect().size
			var wide := Vector2i(size.y * 0.8, size.y * 0.6)
			var from := Vector2i(clampi(int(at.x) - wide.x / 2, 0, size.x - wide.x), clampi(int(at.y) - wide.y / 2, 0, size.y - wide.y))
			img = img.get_region(Rect2i(from, wide))
			img.resize(480, 360, Image.INTERPOLATE_BILINEAR)
			img.save_jpg("%s/%s_%s_%03d.jpg" % [shots, test[0], "tera" if ots else "iso", i], 0.9)
	for a in ["attack", "crescent", "counter", "skill_r", "shield_bash", "leaping_slash"]: Input.action_release(a)
	var line := ",".join([test[0], ots, most[0], most[1], hero._special.peak_triangles, hero._special.slowest_build, idle, peak,
			most[0] <= MOST_DRAWS and most[1] <= MOST_TRIANGLES].map(func(v: Variant) -> String: return str(v)))
	out.store_line(line)
	print("[effects] " + line)
