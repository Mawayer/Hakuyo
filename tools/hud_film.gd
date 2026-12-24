extends Node
## Takes stills of the HUD in the states it has, for a look review. Review only.
##   .\tools\godot.ps1 '--' --hud-film --film-dir=C:/some/folder [--film-size=1280x720,3840x2160]
##       [--film-cam=iso,tera] [--film-shot=guardian,duelist]
## Bigger than the screen works too: the window is borderless.

const SHOTS := ["wanderer", "guardian", "guardian_broken", "duelist", "duelist_low", "chain",
		"combo_shieldquake", "combo_spiral", "bar_locked", "settings", "controls", "look_around", "closest", "mark", "roar",
		"crowd", "boss", "help", "pause", "death", "stats", "spawner", "quick_guardian", "quick_duelist",
		"skills_guardian", "skills_duelist", "skills_wanderer", "skills_locked",
		"exp_gain", "level_up", "exp_max",
		"inv_guardian", "inv_duelist", "inv_wanderer", "inv_tip", "inv_drag", "inv_materials", "inv_quest", "inv_looks", "inv_throw", "supplies"]

var hero: Hero
var arena: Node
var rig: Node3D
var hud: Node
var _near := 0.0  ## the zoom to go back to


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
				await _sec(0.1)
	get_tree().quit()


func _set_exp(level: int, points: int, coins: int) -> void:
	var p := Game.arena_progress
	p.set_level(level)
	p.exp_c += points * 100
	p.coins = coins


func _reset() -> void:
	Game.arena_progress.ranks.clear()
	Input.action_release(&"free_look")
	if _near:
		rig.set(_zoom_name(), _near)
		_near = 0.0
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
	Game.close_modals()
	get_tree().get_first_node_in_group("inventory_window").set_process(true)
	hud._pickups.lines.clear()
	hero.potion_cd = 0.0
	hero.meal_cd = 0.0
	hero._end_meal()
	Game.arena_skill_locks = false
	hero.cleanse_burn()
	hero.reset_quickening()
	hero.reset_weapon_awakening()
	hud._combo.set_count(0)


func _zoom_name() -> String:
	return "ots_distance" if rig.is_ots() else "zoom_target"


func _pose(shot: String) -> void:
	var role := Hero.Role.LANCER
	Game.reset_arena_kit()
	if shot in ["wanderer", "skills_wanderer", "inv_wanderer"]:
		role = Hero.Role.FISTS
	elif shot in ["duelist", "duelist_low", "boss", "skills_duelist", "quick_duelist", "combo_spiral", "inv_duelist", "inv_looks", "mark"]:
		role = Hero.Role.SWORDSMAN
	hero.switch_class(role)
	hero.global_position = Vector3.ZERO
	hero.hp = hero.max_hp * 0.83
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	if shot in ["crowd", "mark", "roar"]:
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
		"guardian":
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
		"chain":
			hero.counter_cd = 2.4
			hero._q_window = 2.0
		"bar_locked":
			Game.arena_skill_locks = true
			_set_exp(2, 675, 442)
		"combo_shieldquake":
			hero._q_window = 0.65
		"combo_spiral":
			hero._q_window = 0.65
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
			elif shot == "skills_duelist":  # two of its three points spent
				for n in 2:
					Game.arena_progress.strengthen(&"crystal_flurry", role)
			get_tree().get_first_node_in_group("skill_window").open()
		"inv_guardian", "inv_duelist", "inv_wanderer", "inv_tip", "inv_drag", "inv_materials", "inv_quest", "inv_looks", "inv_throw":
			await _pose_inventory(shot)
		"supplies":  # a potion going down, a meal, finds and a full bag
			hero.apply_burn()
			hero.eat(&"food_salted_pine_skewer")
			hero.meal_left = 512.0
			hero.use_potion()
			hero.potion_cd = 6.4
			for it: Array in [[&"mat_crab_carapace", 2], [&"arm_t1_guardian_gloves", 1], [&"pot_hp_small", 1], [&"arm_sea_gate_bulwark", 1]]:
				Game.pick_up(it[0], it[1])
			Game.bag_full.emit(&"junk_tide_etched_shard")
			await _sec(0.4)
		"pause":
			Game.set_paused(true)
		"settings", "controls":
			Game.set_paused(true)
			Game._settings_button.pressed.emit()
			if shot == "controls":
				Game.settings_page.controls.open()
				Game.settings_page.controls.wait_for(&"crescent")
		"look_around":
			Input.action_press(&"free_look")
			var rig := get_tree().get_first_node_in_group("camera_rig")
			for n in 4:
				rig.look(Vector2(230, -20))
			await _sec(0.3)
		"closest":  # as near as the wheel goes
			_near = rig.get(_zoom_name())
			rig._zoom_input(30.0)
			await _sec(0.8)
		"mark":  # the Duelist's, on the nearest of a pack
			var foe := get_tree().get_first_node_in_group("enemy") as Monster
			foe.global_position = Vector3(0.5, 0, -1.4)
			hero.mark(foe)
			await _sec(0.5)
		"roar":
			Input.action_press(&"skill_r")
			await _sec(0.1)
			Input.action_release(&"skill_r")
			await _sec(0.75)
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


func _pose_inventory(shot: String) -> void:
	var b := Game.arena_bag
	for it: Array in [[&"junk_charred_bead", 14], [&"mat_sea_salt_resin", 6], [&"junk_tide_etched_shard", 3], [&"mat_crab_carapace", 22], [&"qitem_ferry_tag", 2], [&"qitem_indigo_cloth", 1], [&"qitem_offering_bell", 1]]:
		b.add(it[0], it[1])
	var role := Game.hero_role()
	if role != &"":
		b.add(&"arm_sea_gate_bulwark" if role == &"guardian" else &"arm_tidewalker_haori")
		for slot: String in ["helmet", "armor", "boots"]:
			_wear("arm_t1_%s_%s" % [role, slot])
	b.sort()
	b.pin_potion(&"pot_hp_medium")
	if shot == "inv_looks":
		for id: StringName in [&"cos_dusk_outfit", &"cos_ferry_hat", &"cos_dockworker_mantle", &"cos_seam_weapon_skin"]:
			Game.arena_wardrobe.wear(id)
	var w := get_tree().get_first_node_in_group("inventory_window") as InventoryWindow
	w.open()
	w.page.tab = {"inv_materials": 1, "inv_quest": 2, "inv_looks": 3}.get(shot, 0)
	await _sec(0.5)
	w.set_process(false)  # the mouse isn't where the shot wants it
	match shot:
		"inv_tip": w.page.hot = w.page.spot("cell", _cell(&"arm_sea_gate_bulwark"))
		"inv_materials": w.page.hot = w.page.spot("cell", _cell(&"junk_charred_bead"))
		"inv_drag":
			w.drag = w.page.spot("cell", _cell(&"arm_t1_guardian_gloves"))
			w.page.hover((w.page.spot("gear", &"gloves").rect as Rect2).get_center())
		"inv_throw": w.asking = {"cell": _cell(&"junk_charred_bead"), "id": &"junk_charred_bead", "n": 14}
		_: w.page.hot = {}
	w.page.refresh(hero)
	w.tip.refresh(Vector2(860, 330))
	await _sec(0.1)


func _cell(id: StringName) -> int:
	for i in Game.arena_bag.cells.size():
		if Game.arena_bag.cells[i].get("id") == id:
			return i
	return -1


func _wear(id: String) -> void:
	var at := _cell(StringName(id))
	if at >= 0:
		Game.equip_cell(at)
