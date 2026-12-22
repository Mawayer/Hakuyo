extends Node
## Films real gameplay for a look review, and measures how the characters move. Review only.
##   .\tools\godot.ps1 '--' --visual-film=attack,shiori --film-dir=C:/some/folder [--film-cam=iso|tera|close]
##   .\tools\godot.ps1 '--' --visual-film=none --clip-sheet=monster:swipe,shiori:run --film-dir=...
##   .\tools\godot.ps1 --headless --fixed-fps 60 '--' --visual-film=all --film-metrics-only
## Every take runs in real time through the game's own input, AI, hit stop and camera. Frames are kept
## in memory and saved after the take, so saving never slows what is filmed.
## Metrics, per actor and take: how fast a planted foot moves over the floor (a real walk: near 0), `pop` (the largest turn of any bone in one tick, degrees), `still` (share of the take in which
## no bone turned at all).
## A clip sheet is one picture of a clip on the spot, 16 moments from the front and from behind.

const FPS := 25.0
const SIZE := Vector2i(1280, 720)
const OUT := Vector2i(640, 360)
const TAKES := {
	"idle": 5.0, "chase": 4.0, "attack": 6.0, "hit": 5.0, "death": 3.4, "pack": 7.0, "casters": 7.0,
	"shiori": 10.0, "shiori_heal": 5.0,
	"hero_idle": 6.0, "hero_walk": 7.0, "hero_hurt": 4.0, "hero_death": 3.5,
	"warden_walk": 6.0, "warden_claw": 3.4, "warden_reap": 4.0, "warden_lunge": 4.0, "warden_slam": 4.4,
	"warden_toll": 5.4, "warden_phase": 3.6, "warden_death": 3.4,
}

var hero: Hero
var arena: Node
var rig: Node3D
var dir := ""
var cam := "iso"
var metrics_only := false
var _shots: Array[Image] = []
var _filming := false
var _clock := 0.0
var _tracks := {}  # actor -> {name, prev feet, prev rotations, sums}
var _focus: Node3D
var _held := {}


func _ready() -> void:
	process_priority = 200  # after the camera rig
	process_physics_priority = 200  # after every pose and move of the tick
	_run.call_deferred()


func _arg(prefix: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _run() -> void:
	metrics_only = "--film-metrics-only" in OS.get_cmdline_user_args()
	dir = _arg("--film-dir=", ProjectSettings.globalize_path("user://film"))
	if not metrics_only:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(SIZE)
		DirAccess.make_dir_recursive_absolute(dir)
	await _sec(0.6)
	hero = get_tree().get_first_node_in_group("hero") as Hero
	arena = get_tree().get_first_node_in_group("arena")
	rig = get_tree().get_first_node_in_group("camera_rig")
	var want := _arg("--visual-film=", "all")
	for spec in _arg("--clip-sheet=").split(",", false):
		await _clip_sheet(spec.get_slice(":", 0), spec.get_slice(":", 1))
	for id: String in (TAKES.keys() if want == "all" else ([] if want == "none" else Array(want.split(",")))):
		for c in _arg("--film-cam=", "iso").split(","):
			cam = c
			await _take(id)
	get_tree().quit()


func _sec(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _process(delta: float) -> void:
	_aim_camera()
	if not _filming or metrics_only:
		return
	_clock += delta / maxf(Engine.time_scale, 0.001)
	if _clock >= 1.0 / FPS:
		_clock = fmod(_clock, 1.0 / FPS)
		_shoot.call_deferred()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	# the isometric view is cropped to the fight; the boss needs the whole of his bigger floor
	if cam == "iso" and is_instance_valid(_focus):
		var w := im.get_width() * (3 if _focus is BossBellWarden else 2) / 4
		var h := w * 9 / 16
		im = im.get_region(Rect2i((im.get_width() - w) / 2, (im.get_height() - h) / 2 - im.get_height() / 24, w, h))
	_shots.append(im)


## tera: the game's own over-the-shoulder camera, turned like a player would toward the focus.
## close: a side view for checking feet and hands (not a game view).
func _aim_camera() -> void:
	if rig == null or not is_instance_valid(_focus):
		return
	if cam == "tera":
		var to := CombatMath.flat(_focus.global_position - hero.global_position)
		if _focus != hero and to.length() > 0.4:
			rig.ots_yaw = lerp_angle(rig.ots_yaw, atan2(-to.x, -to.z), 0.12)
	elif cam == "close":
		var at := _focus.get_global_transform_interpolated().origin
		var big := 2.2 if _focus is BossBellWarden else 1.0
		var c: Camera3D = rig.camera
		c.projection = Camera3D.PROJECTION_PERSPECTIVE
		c.fov = 32.0
		c.global_position = at + Vector3(2.6, 1.15, 2.6) * big
		c.look_at(at + Vector3.UP * 0.55 * big)


func _clip_sheet(section: String, clip: String) -> void:
	for a: Node3D in _monsters() + [hero]:
		a.visible = false
	for c in get_tree().current_scene.get_children():
		if c is CanvasLayer:
			c.visible = false
	var v := CharacterVisual.new()
	v.config_section = section
	add_child(v)
	v.global_position = Vector3.ZERO
	v.set_physics_process(false)
	v.tree.active = false
	v.anim_player.active = true
	v.anim_player.play(clip)
	v.anim_player.speed_scale = 0.0
	rig.set_process(false)
	rig.set_physics_process(false)
	var big := v._skeleton_height()
	var c: Camera3D = rig.camera
	c.projection = Camera3D.PROJECTION_PERSPECTIVE
	c.fov = 30.0
	c.global_position = Vector3(2.4, 1.3, 2.4) * big
	c.look_at(Vector3.UP * 0.5 * big)
	var tile := Vector2i(300, 300)
	var sheet := Image.create(tile.x * 8, tile.y * 4, false, Image.FORMAT_RGB8)
	var length := v.anim_player.get_animation(clip).length
	for i in 32:
		v.rotation.y = -PI * 0.5 if i < 16 else PI * 0.25  # facing right and to the camera / away
		v.anim_player.seek(length * float(i % 16) / 15.0, true)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im = im.get_region(Rect2i((im.get_width() - im.get_height()) / 2, 0, im.get_height(), im.get_height()))
		im.resize(tile.x, tile.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, tile), Vector2i(tile.x * (i % 8), tile.y * (i / 8)))
	sheet.save_jpg(dir.path_join("sheet_%s_%s.jpg" % [section, clip]), 0.9)
	print("[film] sheet %s:%s %.2f s, one picture every %.3f s" % [section, clip, length, length / 15.0])
	v.queue_free()
	for a: Node3D in _monsters() + [hero]:
		a.visible = true
	rig.set_process(true)
	rig.set_physics_process(true)


# ================================================================ metrics
func _physics_process(delta: float) -> void:
	if not _filming:
		return
	for actor: Node3D in _tracks:
		if not is_instance_valid(actor):
			continue
		var t: Dictionary = _tracks[actor]
		var vis: CharacterVisual = actor.visual
		var sk := vis.skeleton
		if sk == null:
			continue
		var feet := [vis.bone_world("LeftToeBase"), vis.bone_world("RightToeBase")]
		var rots: Array[Quaternion] = []
		var turn := 0.0
		for i in sk.get_bone_count():
			var q := sk.get_bone_pose_rotation(i)
			if not t.rots.is_empty():
				var a := rad_to_deg(q.angle_to(t.rots[i]))
				if a > turn:
					turn = a
					if a > float(t.pop):
						t.pop = a
						t.pop_at = "%s %.2fs %s" % [sk.get_bone_name(i), t.time, vis.current_clip()]
			rots.append(q)
		if not t.feet.is_empty() and Engine.time_scale > 0.5:
			var moved: float = CombatMath.flat(actor.global_position - t.pos).length() / delta
			t.ticks += 1
			t.log.append([moved, feet[0].y, CombatMath.flat(feet[0] - t.feet[0]).length() / delta,
					feet[1].y, CombatMath.flat(feet[1] - t.feet[1]).length() / delta])
			if turn < 0.005:
				t.still += 1
		t.time += delta
		t.feet = feet
		t.rots = rots
		t.pos = actor.global_position


func _track(id: String, actor: Node3D) -> void:
	_tracks[actor] = {"id": id, "feet": [], "rots": [], "pos": actor.global_position, "log": [], "ticks": 0, "pop": 0.0, "pop_at": "", "still": 0, "time": 0.0}


## A foot carries weight while its toe is within CONTACT of the lowest it gets in the take.
const CONTACT := 0.015


func _report(id: String) -> void:
	for actor: Node3D in _tracks:
		var t: Dictionary = _tracks[actor]
		var low := [INF, INF]
		for r: Array in t.log:
			low = [minf(low[0], r[1]), minf(low[1], r[3])]
		var walk := [0.0, 0.0, 0]  # speed, slide, contacts, while the body moves / stands
		var stand := [0.0, 0]
		var steady := [0.0, 0]  # slide and contacts while the speed held for 0.15 s: a walk, no start or stop
		for i in t.log.size():
			var r: Array = t.log[i]
			var even: bool = i >= 18 and r[0] > 0.3 and absf(r[0] - t.log[i - 18][0]) < 0.15 and absf(r[0] - t.log[i - 9][0]) < 0.15
			for k in 2:
				if r[1 + 2 * k] > low[k] + CONTACT:
					continue
				if even:
					steady = [steady[0] + r[2 + 2 * k], steady[1] + 1]
				if r[0] > 0.2:
					walk = [walk[0] + r[0], walk[1] + r[2 + 2 * k], walk[2] + 1]
				else:
					stand = [stand[0] + r[2 + 2 * k], stand[1] + 1]
		var w := maxi(walk[2], 1)
		print("[film] %-16s %-12s moving %.2f m/s, planted foot slides %.2f m/s (%.2f at a steady pace); standing %.2f m/s; lowest toe %.3f m; pop %.0f deg (%s); still %d%%" % [
				id, t.id, walk[0] / w, walk[1] / w, steady[0] / maxi(steady[1], 1), stand[0] / maxi(stand[1], 1), minf(low[0], low[1]), t.pop, t.pop_at,
				100 * int(t.still) / maxi(int(t.ticks), 1)])


# ================================================================ stage
func _hold(action: String, on := true) -> void:
	if on:
		Input.action_press(action)
		_held[action] = true
	else:
		Input.action_release(action)
		_held.erase(action)


func _tap(action: String) -> void:
	_hold(action)
	await _sec(0.05)
	_hold(action, false)


func _put(a: Node3D, at: Vector3, look: Vector3) -> void:
	a.global_position = at
	a.facing_yaw = Hero.yaw_of(CombatMath.flat(look - at).normalized())
	a.rotation.y = a.facing_yaw
	a.reset_physics_interpolation()


func _monsters() -> Array:
	return get_tree().get_nodes_in_group("enemy")


func _spawn(kind: int, at: Vector3) -> Monster:
	var sp := get_tree().get_first_node_in_group("monster_spawner")
	sp.spawn(kind, 1, false)
	var m: Monster = sp.spawned[-1]
	_put(m, at, hero.global_position)
	return m


func _reset(boss: bool, shiori: bool, role: int) -> void:
	for a: String in _held.keys():
		Input.action_release(a)
	_held.clear()
	TimeManager.clear_all()
	if rig.is_ots():
		rig.set_mode(rig.Mode.ISO, false)
	if hero.state == Hero.State.DEAD:
		get_tree().reload_current_scene()
		await _sec(0.5)
		hero = get_tree().get_first_node_in_group("hero") as Hero
		arena = get_tree().get_first_node_in_group("arena")
		rig = get_tree().get_first_node_in_group("camera_rig")
	get_tree().get_first_node_in_group("monster_spawner").clear_spawned()
	arena.set_shiori_enabled(false)
	arena.set_boss_mode(boss)
	await _sec(0.1)
	if shiori:
		arena.set_shiori_enabled(true)
	hero.switch_class(role)
	hero.hp = hero.max_hp
	hero.combat_time = 0.0
	hero.crit_rate = 0.0
	_put(hero, Vector3.ZERO, Vector3(1, 0, -1))
	for c in get_tree().current_scene.get_children():
		if c is CanvasLayer:
			c.visible = false


func _take(id: String) -> void:
	var boss := id.begins_with("warden")
	await _reset(boss, id.begins_with("shiori"), Hero.Role.SWORDSMAN)
	seed(7)
	_tracks.clear()
	_shots.clear()
	var m := get_tree().get_first_node_in_group("enemy") as Monster
	if m.state == Monster.State.DEAD:
		m.respawn()
	m.hp = m.max_hp
	m.passive = true
	m._spawn_immune = 0.0
	_put(m, Vector3(1.9, 0, -1.9), Vector3.ZERO)
	_focus = m
	hero.god_mode = true
	match id:
		"idle": m._set_state(Monster.State.IDLE)
		"chase": _put(m, Vector3(3.2, 0, -3.2), Vector3.ZERO)
		"attack": m.passive = false
		"hit", "death": _put(m, Vector3(0.8, 0, -0.8), Vector3.ZERO)
		"pack":
			m.passive = false
			for at: Vector3 in [Vector3(-3, 0, 1), Vector3(-1, 0, -3), Vector3(3, 0, 2)]:
				_track("cultist", _spawn(0, at))
		"casters":
			_put(m, Vector3(0, 0, -30), Vector3.ZERO)
			for k in [[1, Vector3(-2.6, 0, -0.6), "caster"], [2, Vector3(-0.6, 0, -2.6), "summoner"], [3, Vector3(-3, 0, -3), "dungeon_boss"]]:
				_track(k[2], _spawn(k[0], k[1]))
				_focus = _monsters()[-1]
		"shiori", "shiori_heal":
			_put(m, Vector3(4.0, 0, -4.0), Vector3.ZERO)
			m._set_state(Monster.State.IDLE)
			m.set_physics_process(false)
			var s := get_tree().get_first_node_in_group("shiori") as Node3D
			_put(s, Vector3(0.9, 0, 1.2), Vector3.ZERO)
			_focus = s if cam == "close" else hero
			_track("shiori", s)
	if id.begins_with("hero"):
		_focus = hero
		_put(m, Vector3(4.0, 0, -4.0), Vector3.ZERO)
		m.set_physics_process(false)
		_track("hero", hero)
	elif not id.begins_with("shiori") and id != "casters":
		_track("warden" if boss else "cultist", m)
	if boss:
		_put(m, Vector3(1.6, 0, -1.6), Vector3.ZERO)
	if cam == "tera":
		rig.set_mode(rig.Mode.OTS, false)
	else:
		rig.apply_settings()
		rig.zoom_target = Game.tuning.camera_start_size  # not the zoom saved on this PC: takes stay comparable
		rig.zoom_size = rig.zoom_target
		rig.camera.size = rig.zoom_size
	await _sec(0.35)
	_clock = 0.0
	_filming = true
	var t0 := Time.get_ticks_usec()
	_script(id, m)
	await _sec(TAKES[id])
	_filming = false
	_report("%s/%s" % [id, cam])
	m.set_physics_process(true)
	if metrics_only:
		return
	print("[film] %s: %d frames in %.1f s real" % [id, _shots.size(), (Time.get_ticks_usec() - t0) / 1e6])
	var out := dir.path_join("%s_%s" % [id, cam])
	DirAccess.make_dir_recursive_absolute(out)
	for i in _shots.size():
		_shots[i].resize(OUT.x, OUT.y, Image.INTERPOLATE_BILINEAR)
		_shots[i].save_jpg(out.path_join("%03d.jpg" % i), 0.92)
	_shots.clear()


## What happens in each take, as a player would do it.
func _script(id: String, m: Monster) -> void:
	match id:
		"attack":
			hero.god_mode = true
		"hit":
			await _sec(0.5)
			for i in 7:
				await _tap("attack")
				await _sec(0.33)
		"death":
			await _sec(0.4)
			m.hp = 1.0
			await _tap("attack")
		"pack":
			for i in 4:
				await _sec(1.3)
				await _tap("attack")
		"shiori":
			for leg in [["move_up", 1.6], ["", 1.0], ["move_right", 1.5], ["move_down", 1.5], ["", 1.2], ["move_left", 1.4], ["", 1.5]]:
				if leg[0] != "": _hold(leg[0])
				await _sec(leg[1])
				if leg[0] != "": _hold(leg[0], false)
		"shiori_heal":
			hero.god_mode = false
			await _sec(0.6)
			hero.hp = hero.max_hp * 0.3
		"hero_idle":
			await _sec(2.0)
			hero.enter_combat()
		"hero_walk":
			for leg in [[["move_up"], 1.2], [[], 0.6], [["move_right"], 1.0], [["move_right", "move_down"], 0.8], [["move_left"], 1.0], [[], 0.8], [["move_up"], 0.9]]:
				for a: String in leg[0]: _hold(a)
				await _sec(leg[1])
				for a: String in leg[0]: _hold(a, false)
		"hero_hurt", "hero_death":
			hero.god_mode = false
			await _sec(0.6)
			for i in (3 if id == "hero_hurt" else 1):
				if id == "hero_death": hero.hp = 1.0
				var hit := HitInfo.new()
				hit.attacker = m
				hit.source_pos = hero.global_position + [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0)][i]
				hit.kind = &"monster"
				hit.raw_damage = 10.0
				hit.knock_dir = CombatMath.flat(hero.global_position - hit.source_pos).normalized()
				hit.knockback = Game.tuning.monster_knockback
				hit.stagger = 0.32
				hit.hitstop = Game.tuning.monster_hitstop
				hit.shake = Game.tuning.monster_shake
				hero.receive_hit(hit)
				await _sec(1.1)
		"warden_walk":
			for a in ["move_down", "move_right", "move_up"]:
				_hold(a)
				await _sec(1.8)
				_hold(a, false)
		"warden_claw", "warden_reap", "warden_lunge", "warden_slam", "warden_toll":
			await _sec(0.4)
			m.passive = true
			(m as BossBellWarden).force_move({"warden_claw": &"claw_sweep", "warden_reap": &"twin_reap", "warden_lunge": &"sea_gate_lunge",
					"warden_slam": &"crimson_bell_slam", "warden_toll": &"echoing_toll"}[id])
		"warden_phase":
			await _sec(0.4)
			(m as BossBellWarden)._enter_phase2()
		"warden_death":
			await _sec(0.4)
			m._die()
