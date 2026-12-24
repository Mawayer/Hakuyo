extends SceneTree
## Crowd stress test in the arena: the real monster AI, hit checks and toon/outline
## materials, with the autopilot playing the Swordsman (--class=fists|lancer|swordsman). See docs/PERF_BUDGET.md.
##
##   godot --path . -s tools/perf/stress_test.gd -- --enemies=monster:4,caster:1,summoner:1,boss:1 [--extras=maiden] [--seconds=30] [--class=swordsman]
##
## Run it only when no other Godot is running. VSync off, 1920x1080 window, Low then
## Medium. Enemies can't die, so the whole crowd stays on screen. Kinds other than
## "monster" are wired in here at run time (game code and assets.cfg are not changed);
## they need their models under assets/.
##
## --shiori adds the live healer with all her effects forced at once (a worse case than play can
## make): two heal bursts always on and the HUD speech line always up. --shiori=live adds her
## without forcing anything.

## --gear: on Low only, takes turns between the hero in the starter look (the first models, no leaves) and in full
## gear, 5 s each, both in Quickening (the starter look without its shell of light, as before D183), --seconds in all per look. Also times the frame in which each weapon is first put on.

const WARMUP := 4.0
const FULL_GEAR := {
	"lancer": [&"arm_sea_gate_bulwark", &"arm_t2_guardian_helmet", &"arm_t2_guardian_gloves", &"arm_t2_guardian_boots", &"sec_t3_kite", &"wpn_stormfork"],
	"swordsman": [&"arm_tidewalker_haori", &"arm_t2_duelist_helmet", &"arm_t2_duelist_gloves", &"arm_t2_duelist_boots", &"wpn_cinder_gale"],
}
## --class-skill keeps casting the class's C attack (Leaping Slash, Shield Bash) once a second.
## Model and attack clip for the kinds the game doesn't wire in yet.
const KINDS := {
	"caster": {"model": "cultist_caster", "height": 1.15, "attack": "swipe", "prop": ["cultist_staff", "RightHand"]},
	"summoner": {"model": "cultist_summoner", "height": 1.15, "attack": "swipe", "prop": ["cultist_censer", "RightHand"]},
	"boss": {"model": "boss_dungeon_1", "height": 1.9, "attack": "swipe_attack"},
	"bellwarden": {"model": "boss_bell_warden", "height": 2.4, "attack": "attack"},
	"maiden": {"model": "shrine_maiden", "height": 1.15, "idle": "idle_float"},
}

var _seconds := 30.0
var _enemies: Array[String] = []
var _extras: Array[String] = []
var _class := "swordsman"  # the busiest: two blades and their trails
var _bot: Node
var _nodes: Array[Node3D] = []
var _with_shiori := false
var _force_fx := true
var _ots := false  ## --tera-cam: the over-the-shoulder camera, turned toward the nearest enemy
var _shiori: CharacterBody3D
var _gear := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var v := arg.get_slice("=", 1)
		if arg.begins_with("--class="):
			_class = v
		if arg.begins_with("--seconds="):
			_seconds = float(v)
		elif arg.begins_with("--enemies="):
			for part in v.split(","):
				for i in int(part.get_slice(":", 1)):
					_enemies.append(part.get_slice(":", 0))
		elif arg.begins_with("--extras="):
			_extras.assign(v.split(","))
		elif arg == "--shiori=live":
			_with_shiori = true
			_force_fx = false
		elif arg == "--shiori":
			_with_shiori = true
		elif arg == "--tera-cam":
			_ots = true
		elif arg == "--gear":
			_gear = true
		elif arg == "--class-skill":
			physics_frame.connect(_cast_class_skill)
	var game := root.get_node("Game")
	game.automated = true
	game.start_ots_camera = _ots
	game.start_class = {"fists": 1, "lancer": 2, "swordsman": 3}.get(_class, 3)
	game.mouse_facing = true  # the autopilot aims through aim_override
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(DisplayServer.screen_get_position(DisplayServer.get_primary_screen()) + Vector2i(100, 60))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for kind in _enemies + _extras:
		if kind != "monster" and not _register(kind):
			quit(2)
			return

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var first: Node3D = main.get_node("Monster")
	first.free()
	var monster_scene: PackedScene = load("res://scenes/monster.tscn")
	for i in _enemies.size():
		var m: Node3D = monster_scene.instantiate()
		m.get_node("Visual").config_section = _enemies[i]
		if _enemies[i] in ["caster", "summoner"]:
			m.set("archetype", StringName(_enemies[i]))  # they throw bolts, as in the game
		var angle := TAU * i / _enemies.size()
		var radius := 3.4 if _enemies.size() <= 8 or i % 2 == 0 else 2.2
		m.position = Vector3(cos(angle), 0, sin(angle)) * radius
		main.add_child(m)
		m.max_hp = 1e9
		m.hp = 1e9
		_nodes.append(m)
	for kind in _extras:
		var v := Node3D.new()
		v.set_script(load("res://scripts/actors/character_visual.gd"))
		v.config_section = kind
		v.position = Vector3(-1.2, 0, 1.6)
		main.add_child(v)

	_bot = load("res://scripts/core/benchmark.gd").new()
	_bot.set("keep_class", true)
	root.add_child(_bot)
	physics_frame.connect(_aim_at_nearest)
	if _with_shiori:
		await process_frame
		_shiori = get_first_node_in_group("arena").set_shiori_enabled(true)
		if _force_fx:
			physics_frame.connect(_force_shiori_fx)
			RenderingServer.frame_pre_draw.connect(_force_shiori_line)

	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	print("[stress] GPU %s, window %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size()])
	if _gear:
		game.set_quality(0)
		await _compare_gear(vp, game)
		quit()
		return
	for quality in [0, 1]:
		game.set_quality(quality)
		await _wait(WARMUP)
		await _measure(vp, game.quality_name())
	quit()


## Adds a config section for a model the game doesn't load yet, copied from the monster's.
func _register(kind: String) -> bool:
	var spec: Dictionary = KINDS.get(kind, {})
	if spec.is_empty():
		printerr("[stress] unknown kind: " + kind)
		return false
	var path := "res://assets/characters/%s/%s.glb" % [spec.model, spec.model]
	if not ResourceLoader.exists(path):
		printerr("[stress] %s needs %s" % [kind, path])
		return false
	AssetConfig.sections()  # loads the config once
	var cfg: ConfigFile = AssetConfig._cfg
	if not cfg.has_section(kind):
		AssetConfig.borrow_monster(kind, path, spec.height, spec.get("attack", ""))
		if spec.has("idle"):
			cfg.set_value(kind, "clips", {"idle": {"clip": spec.idle, "loop": true, "loco": 0.0}})
			cfg.set_value(kind, "loco_phase", {})
		if spec.has("prop"):
			var prop: String = spec.prop[0]
			var section := "prop_" + prop
			cfg.set_value(section, "owner", kind)
			cfg.set_value(section, "model", "res://assets/props/%s/%s.glb" % [prop, prop])
			cfg.set_value(section, "bone", spec.prop[1])
			cfg.set_value(section, "size", 1.0)
	return true


## Two extra leaf bursts, topped up.
func _force_shiori_fx() -> void:
	var fx := root.get_node("Fx")
	var hero: Node3D = get_first_node_in_group("hero")
	if fx.active_leaves().size() < 2:
		fx.leaves(hero.global_position * Vector3(1, 0, 1), 8)
		fx.leaves(_shiori.global_position, 5)


func _force_shiori_line() -> void:
	var hud := get_first_node_in_group("hud")
	var panel: Control = hud.get("_shiori_line_panel")
	panel.visible = true
	(panel.get_node("Line") as Label).text = "Violet is borrowed shrine craft — block it. Red is older. Step clear."


## Shield Bash or Leaping Slash once a second, whatever its cooldown; as if a hit had just been blocked.
func _cast_class_skill() -> void:
	var hero: Node = get_first_node_in_group("hero")  # typed as Hero, this script would compile it before the autoloads
	if hero == null or Engine.get_physics_frames() % Engine.physics_ticks_per_second != 0:
		return
	hero.leap_cd = 0.0
	hero.bash_cd = 0.0
	hero._bash_window = 0.5
	hero._buffer = &"shield_bash" if hero.role == 2 else &"leaping_slash"
	hero._buffer_age = 0.0


## The autopilot fights whichever enemy is nearest.
func _aim_at_nearest() -> void:
	var hero: Node3D = get_first_node_in_group("hero")
	if hero == null:
		return
	var best: Node3D = null
	for m in _nodes:
		if best == null or m.global_position.distance_squared_to(hero.global_position) < best.global_position.distance_squared_to(hero.global_position):
			best = m
	_bot.set("_monster", best)
	if _ots and best:
		var rig := get_first_node_in_group("camera_rig")
		var to := best.global_position - hero.global_position
		rig.ots_yaw = lerp_angle(rig.ots_yaw, atan2(-to.x, -to.z), 0.05)


func _compare_gear(vp: RID, game: Node) -> void:
	var hero: Node = get_first_node_in_group("hero")
	await _wait(WARMUP)
	for id: StringName in _weapons_of(game):
		game.gear().put_on(id)
		var t := Time.get_ticks_usec()
		hero._dress()
		var dressed := (Time.get_ticks_usec() - t) / 1000.0
		print("[stress] first %s: %.1f ms to put on" % [id, dressed])
		await _wait(0.3)
	var shell: ShaderMaterial = hero.visual._aura
	var spent := [0.0, 0.0]
	var frames := [[], []]
	var tris := [0, 0]
	var draws := [0, 0]
	for turn in int(_seconds / 5.0) * 2:
		var full := turn % 2
		game.reset_arena_kit()
		if full:
			for id: StringName in FULL_GEAR[_class]:
				game.gear().put_on(id)
		hero._dress()
		if not full:  # main's own models
			var v: Node = hero.visual
			for prop: Node3D in [v.weapon_prop, v.shield_prop, v.twin_prop]:
				v.set_prop_model(prop, "")
		hero.reset_quickening()
		hero._update_quick_glow(1.0)
		hero.visual._aura = shell if full else null
		hero.try_quickening()
		await _wait(0.6)
		var start := Time.get_ticks_usec()
		var last := start
		while last - start < 5_000_000:
			await process_frame
			var now := Time.get_ticks_usec()
			frames[full].append((now - last) / 1000.0)
			last = now
			draws[full] = maxi(draws[full], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			tris[full] = maxi(tris[full], int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		spent[full] += (last - start) / 1000.0
	var fps := [0.0, 0.0]
	for full in 2:
		var times: Array = frames[full]
		times.sort()
		var slow := times.slice(-maxi(times.size() / 100, 1))
		fps[full] = times.size() / float(spent[full]) * 1000.0
		print("[stress] %s %s | %d enemies | Low avg %.1f FPS | 1%% low %.1f FPS | draws %d | tris %d" % [_class, ["starter look", "full gear"][full],
				_nodes.size(), fps[full], 1000.0 * slow.size() / slow.reduce(func(a: float, b: float) -> float: return a + b), draws[full], tris[full]])
	print("[stress] %s full gear against the starter look: %+.1f%%" % [_class, (fps[1] / fps[0] - 1.0) * 100.0])


func _weapons_of(game: Node) -> Array:
	return load("res://scripts/core/loot.gd").arena_pool(game.hero_role()).filter(func(id: StringName) -> bool: return String(id).begins_with("wpn_") or String(id).begins_with("sec_"))


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _measure(vp: RID, quality_name: String) -> void:
	var times := PackedFloat32Array()
	var draws := 0
	var tris := 0
	var cpu := 0.0
	var gpu := 0.0
	var process := 0.0
	var physics := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while (last - start) / 1e6 < _seconds:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		tris = maxi(tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		process += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var n := times.size()
	var total := (last - start) / 1000.0
	times.sort()
	var low_n := maxi(n / 100, 1)
	var low := 0.0
	for i in low_n:
		low += times[n - 1 - i]
	print("[stress] %s | %d enemies | avg %.1f FPS (%.2f ms) | 1%% low %.1f FPS | worst %.1f ms | draws %d | tris %d | render cpu %.2f gpu %.2f ms | process %.2f physics %.2f ms | texture mem %.0f MB" % [
		quality_name, _nodes.size(), n / total * 1000.0, total / n, 1000.0 / (low / low_n), times[n - 1],
		draws, tris, cpu / n, gpu / n, process / n, physics / n,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
