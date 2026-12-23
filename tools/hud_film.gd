extends Node
## Takes stills of the HUD in the states it has, for a look review. Review only.
##   .\tools\godot.ps1 '--' --hud-film --film-dir=C:/some/folder [--film-size=1280x720,3840x2160]
##       [--film-cam=iso,tera] [--film-shot=guardian,duelist]
## Bigger than the screen works too: the window is borderless.

const SHOTS := ["wanderer", "guardian", "guardian_broken", "duelist", "duelist_low", "chain", "bar_prompt",
		"combo_shieldquake", "combo_spiral", "combo_spiral_mp", "bar_locked",
		"crowd", "boss", "help", "pause", "death", "stats", "spawner", "quick_guardian", "quick_duelist",
		"skills_guardian", "skills_duelist", "skills_wanderer", "skills_locked",
		"exp_gain", "level_up", "exp_max"]

var hero: Hero
var arena: Node
var rig: Node3D
var hud: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _sec(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _run() -> void:
	var dir := _arg("--film-dir=", ProjectSettings.globalize_path("user://hud_film"))
	DirAccess.make_dir_recursive_absolute(dir)
	await _sec(0.8)
	hero = get_tree().get_first_node_in_group("hero") as Hero
	arena = get_tree().get_first_node_in_group("arena")
	rig = get_tree().get_first_node_in_group("camera_rig")
	hud = get_tree().get_first_node_in_group("hud")
	hero.god_mode = true
	_set_exp(4, 675, 442)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	var mode := Game.chain_prompt_mode
	for size in _arg("--film-size=", "1920x1080").split(","):
		DisplayServer.window_set_size(Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1))))
		DisplayServer.window_set_position(Vector2i.ZERO)
		await _sec(0.4)
		for cam in _arg("--film-cam=", "iso,tera").split(","):
			for shot in _arg("--film-shot=", ",".join(SHOTS)).split(","):
				if rig.is_ots() != (cam == "tera"):
					rig.set_mode(1 if cam == "tera" else 0, false)
				await _pose(shot)
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				image.save_png("%s/%s_%s_%s.png" % [dir, shot, cam, size])
				print("[hud-film] %s %s asked %s got %s" % [shot, cam, size, image.get_size()])
				_reset()
				Game.chain_prompt_mode = mode
				await _sec(0.1)
	get_tree().quit()


func _set_exp(level: int, points: int, coins: int) -> void:
	var p := Game.arena_progress
	p.set_level(level)
	p.exp_c += points * 100
	p.coins = coins


func _reset() -> void:
	_set_exp(4, 675, 442)
	Game.last_death_loss = 0
	hud._level_banner._t = 0.0
	get_tree().paused = false
	Game.set_paused(false)
	arena.set_boss_mode(false)
	arena.set_shiori_enabled(false)
	get_tree().get_first_node_in_group("monster_spawner").clear_spawned()
	get_tree().get_first_node_in_group("controls_panel").visible = false
	for group: String in ["arena_stats_panel", "monster_spawner"]:
		var panel := get_tree().get_first_node_in_group(group)
		if panel.visible:
			panel.toggle()
	get_tree().get_first_node_in_group("skill_window").close()
	Game.arena_skill_locks = false
	hero.cleanse_burn()
	hero.reset_quickening()
	hero.reset_weapon_awakening()
	hud._combo.set_count(0)


func _pose(shot: String) -> void:
	var role := Hero.Role.LANCER
	if shot in ["wanderer", "skills_wanderer"]:
		role = Hero.Role.FISTS
	elif shot in ["duelist", "duelist_low", "boss", "skills_duelist", "quick_duelist", "combo_spiral", "combo_spiral_mp"]:
		role = Hero.Role.SWORDSMAN
	hero.switch_class(role)
	hero.global_position = Vector3.ZERO
	hero.hp = hero.max_hp * 0.83
	hero.reserve.mp = 24.0
	Game.chain_prompt_mode = "bar" if shot == "bar_prompt" else "hero"
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	if shot == "crowd":
		for kind in 4:
			spawner.spawn(kind, 2 if kind < 3 else 1, false)
	elif shot == "boss":
		arena.set_boss_mode(true)
		arena.set_shiori_enabled(true)
	elif shot == "quick_duelist":
		arena.set_shiori_enabled(true)
	for node in get_tree().get_nodes_in_group("enemy"):
		var m := node as Monster
		m.passive = true
	await _sec(0.9)
	hero.hp = hero.max_hp * 0.83
	hud._hp_bar.snap(0.83)
	var i := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		var m := node as Monster
		m.hp = m.max_hp * [0.62, 0.95, 0.4, 0.8, 0.25][i % 5]
		i += 1
	hero.combo_changed.emit(11 if shot == "boss" else 6)
	match shot:
		"wanderer":
			hero.hp = hero.max_hp * 0.71
		"guardian", "bar_prompt":
			hero.guard_meter = hero.guard_max * 0.68
			hero.rush_cd = 3.2
			hero.r_cd = 6.1
			hero._bash_window = 1.4
			hero.awaken_weapon()
		"guardian_broken":
			hero.guard_meter = hero.guard_max * 0.18
			hero.guard_broken = true
			hero.apply_burn()
			hero.hp = hero.max_hp * 0.6
		"duelist", "boss":
			hero.leap_cd = 4.1
			hero.rush_cd = 1.8
			hero._q_window = 2.2
			hero.rolls = 1
			hero.apply_burn()
		"duelist_low":
			hero.hp = hero.max_hp * 0.19
			hero.reserve.mp = 5.0
		"chain":
			hero.counter_cd = 2.4
			hero._q_window = 2.0
		"bar_locked":
			Game.arena_skill_locks = true
			_set_exp(2, 675, 442)
		"combo_shieldquake":
			hero._q_window = 0.65
		"combo_spiral", "combo_spiral_mp":
			hero._q_window = 0.65
			if shot == "combo_spiral_mp":
				hero.reserve.mp = 2.0
		"help":
			get_tree().get_first_node_in_group("controls_panel").toggle()
		"quick_guardian", "quick_duelist":
			(get_tree().get_first_node_in_group("enemy") as Monster).global_position = Vector3(1.9, 0, -1.2)
			hero.try_quickening()
			hero.quickening_left = 23.4 if shot == "quick_guardian" else 4.2
			hero.quickening_cd = 53.4 if shot == "quick_guardian" else 34.2
			if shot == "quick_duelist":
				hero.apply_burn()
			await _sec(0.8)
		"stats":
			get_tree().get_first_node_in_group("arena_stats_panel").toggle()
			hero.apply_burn()
		"spawner":
			get_tree().get_first_node_in_group("monster_spawner").toggle()
			Game.note_posted.emit("Spawned 3 x Hooded Cultist")
		"skills_guardian", "skills_duelist", "skills_wanderer", "skills_locked":
			if shot == "skills_locked":
				Game.arena_skill_locks = true
				_set_exp(2, 675, 442)
			get_tree().get_first_node_in_group("skill_window").open()
		"pause":
			Game.set_paused(true)
		"exp_gain":  # part of the way up
			Game.arena_progress.gain(34500, 30)
			await _sec(0.02)
		"level_up":
			Game.arena_skill_locks = true
			Game.arena_progress.gain(97500, 120)
			await _sec(0.75)
		"exp_max":
			_set_exp(10, 0, 12345)
		"death":
			Game.last_death_loss = 6600
			hud._death_t = 3.0
			hero.state = Hero.State.DEAD
			await _sec(0.05)
	if shot == "crowd":
		Game.note_posted.emit("Skill and enemy notes land here")
	await _sec(0.25)
