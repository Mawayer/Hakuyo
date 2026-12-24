extends Node
## Pictures of Region 1 as the player sees it, in both cameras:
## `tools/godot.ps1 res://scenes/dusk_coast.tscn '--' --story-film [--out=<folder>] [--low] [--only=<name>]`. --only=story takes the scenes and windows instead,
## --only=map the minimap and the map, and --only=perf takes no pictures but times every spot on Low at 1080p, about a minute (docs/PERF_BUDGET.md).

const SPOTS := {
	"wreck": Vector3(43.6, 0.9, -26), "harbor": Vector3(91, 1.5, -31), "camp_1a": Vector3(60, 2.35, -61),
	"crab_1b": Vector3(82, 3.5, -78), "shrine": Vector3(92, 12.5, -144), "elite_3d": Vector3(214, 12.5, -176),
	"summoner_4b": Vector3(254, 8.5, -137), "gate": Vector3(252.5, 1.53, -94),
}

var out := "user://story_film"
var only := ""
var world: DuskCoast


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--only="):
			only = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	for i in 60:
		await get_tree().process_frame
	world = get_tree().get_first_node_in_group("story_world")
	world.hero.god_mode = true
	if only == "perf":
		await _perf()
		get_tree().quit()
		return
	for spot: String in SPOTS:
		if only != "" and only != spot:
			continue
		for ots in [false, true]:
			world.rig.set_mode(1 if ots else 0, false)
			world.hero.global_position = world.ground.on_floor(SPOTS[spot] + Vector3.UP * 0.5)
			world.hero.reset_physics_interpolation()
			await get_tree().create_timer(1.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, spot, "ots" if ots else "iso"])
			print("[StoryFilm] %s %s: %d draws, %d primitives, %d fps" % [spot, "ots" if ots else "iso",
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second()])
	if only == "" or only == "story":
		await _story()
	if only == "gate":
		await _gate()
	if only == "map":
		await _map()
	get_tree().quit()


## The minimap in both cameras, and the map itself.
func _map() -> void:
	Game.story.start("q1")
	_go(Vector3(91, 1.5, -31))
	for ots in [0, 1]:
		world.rig.set_mode(ots, false)
		await _shot("minimap_%d" % ots, 1.6)
	world.story.map.open()
	await _shot("map", 0.6)
	world.story.map.close()


## Frame times with the camps awake and hunting him: a second to settle, then three measured, at each spot.
func _perf() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i.ZERO)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Game.set_quality(Game.Quality.LOW)
	await world._prime()  # a player's start draws everything once behind the loading card
	for ots in [false, true]:
		var all: Array[float] = []
		var draws := 0
		var tris := 0
		for spot: String in SPOTS:
			world.rig.set_mode(1 if ots else 0, false)
			world.hero.global_position = world.ground.on_floor(SPOTS[spot] + Vector3.UP * 0.5)
			world.hero.reset_physics_interpolation()
			await get_tree().create_timer(1.0, true, false, true).timeout
			var times: Array[float] = []
			var from := Time.get_ticks_usec()
			var last := from
			var d := 0
			var t := 0
			while last - from < 3000000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
				d = maxi(d, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				t = maxi(t, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			print("[StoryPerf] %s %s: %s, %d draws, %d triangles, %d awake" % ["ots" if ots else "iso", spot, _fps(times), d, t, world.camps.active()])
			all.append_array(times)
			draws = maxi(draws, d)
			tris = maxi(tris, t)
		print("[StoryPerf] %s all: %s, most %d draws, %d triangles, window %s" % ["ots" if ots else "iso", _fps(all), draws, tris, DisplayServer.window_get_size()])


func _fps(times: Array[float]) -> String:
	times.sort()
	var sum := 0.0
	for ms in times:
		sum += ms
	var tail := maxi(1, times.size() / 100)
	var slow := 0.0
	for ms: float in times.slice(-tail):
		slow += ms
	return "%d FPS, %d at the 1%% low, worst %.1f ms" % [1000.0 * times.size() / sum, 1000.0 * tail / slow, times[-1]]


## The Sea-Gate, from the first toll to the open chest.
func _gate() -> void:
	Game.story_progress.set_level(4)
	for q: String in ["q1", "q2", "q3", "q4"]:
		Game.story_progress.complete_quest(StoryLog.quest(q).id)
	Game.story.hero_name = "Naomi"
	Game.story.flags = {"class": "guardian", "in_cave": true, "met_shiori": true}
	Game.story_gear.grant(Game.Equipment.PIKE)
	Game.story_gear.grant(Game.Equipment.BUCKLER)
	Game.story.start("q5")
	Game.story.flags["cave_cleared"] = CaveRooms.FIGHTS
	Game.story.flags["cave_shrine"] = true
	get_tree().change_scene_to_file("res://scenes/sea_gate.tscn")
	await get_tree().create_timer(2.5).timeout
	var g := get_tree().current_scene as SeaGate
	g.hero.god_mode = true
	g.hero.global_position = Vector3(0, 0, 7.0)
	g.hero.reset_physics_interpolation()
	await _shot("g01_start")
	g.rig.set_mode(1, false)
	await _shot("g02_start_ots", 1.0)
	for i in 900:
		if g.boss.kneeling:
			break
		if g.boss.can_be_hit():
			var h := HitInfo.new()
			h.attacker = g.hero
			h.raw_damage = 160.0
			h.crit_multiplier = 1.0
			g.boss.take_hit(h)
		await get_tree().create_timer(0.1).timeout
	g.hero.global_position = g.boss.global_position + Vector3(0.6, 0, 2.2)
	g.hero.reset_physics_interpolation()
	await _shot("g03_kneels_ots", 1.8)
	g.rig.set_mode(0, false)
	await _shot("g04_kneels", 0.8)
	g.spots.use("tell")
	await _shot("g05_told", 0.8)
	for i in 80:
		await get_tree().create_timer(0.1).timeout
		if g._chest:
			break
	g.hero.global_position = SeaGate.CHEST + Vector3(-0.6, 0, 1.5)
	await _shot("g06_chest", 1.2)
	g.spots.use("chest")
	await _shot("g07_opened", 0.6)
	g.hud._death_card.lines.assign(["The bell rings on.", "He fell to 38%. Your best is 31%. Your weapon woke. It will wake again.", g.tip(1)])
	g.hero.god_mode = false
	g.hero.hp = 0.0
	g.hero._die()
	await _shot("g08_fell", 2.6)


func _shot(id: String, wait := 0.7) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
	print("[StoryFilm] %s" % id)


func _go(p: Vector3) -> void:
	world.hero.global_position = world.ground.on_floor(p + Vector3.UP * 0.5)
	world.hero.reset_physics_interpolation()


## The windows, cards and scenes of the story.
func _story() -> void:
	var w := world.story
	var s := Game.story
	world.rig.set_mode(0, false)
	w.cards.instant = false
	s.start("q1")
	w.cards.play([{"text": "You turned eighteen. She was dead by supper.", "hold": 30.0}])
	await _shot("s01_card", 2.6)
	w.cards._end()
	w.cards.play([{"text": StoryWorld.NOTE, "look": "paper"}])
	await _shot("s02_note", 1.6)
	w.cards._end()
	_go(StoryWorld.BEACH)
	await _shot("s03_wreck", 1.4)
	_go(Vector3(38, 0.9, -13))
	s.start("s1")
	s.set_flag("named")
	s.start("s1")
	w.toll()
	await _shot("s04_low_water", 2.4)
	world.rig.set_mode(1, false)
	await _shot("s05_low_water_ots", 0.9)
	s.hero_name = "Naomi"
	s.set_flag("note")
	for ots in [0, 1]:
		world.rig.set_mode(ots, false)
		_go(Vector3(90.4, 1.5, -32.6))
		await get_tree().create_timer(1.0).timeout
		w.talk_to("haru")
		w.talk.go_on()
		await _shot("s06_talk_%d" % ots, 0.5)
		w.talk.close()
	world.rig.set_mode(0, false)
	for q: String in ["q1", "q2"]:
		Game.story_progress.complete_quest(StoryLog.quest(q).id)
	s.active.erase("q1")
	s.flags["class"] = "guardian"
	Game.story_progress.gain(0, 300)
	w.shop.open()
	await _shot("s07_shop", 0.4)
	w.shop.close()
	Game.story_progress.set_level(3)
	s.start("q3")
	(get_tree().get_first_node_in_group("quest_window") as QuestWindow).open()
	await _shot("s08_log", 0.4)
	Game.close_modals()
	_go(Vector3(92, 12.5, -144))
	await _shot("s09_shrine", 1.5)
	for ots in [0, 1]:
		world.rig.set_mode(ots, false)
		w.memory.begin("guardian" if ots == 0 else "duelist")
		await _shot("s10_memory_%d" % ots, 2.4)
		w.memory._end()
	world.rig.set_mode(0, false)
	s.start("s2")
	_go(Vector3(24, 4.2, -91.5))
	await get_tree().create_timer(1.5).timeout
	w.toll()
	await _shot("s11_washers", 1.6)
	s.flags["ember"] = true
	w._on_cleared(&"3A")
	_go(StoryWorld.TRAIL.T1[1] + Vector3(1.4, 0, 1.2))
	w.light("T1")
	await _shot("s12_lantern", 1.4)
	Game.story_progress.complete_quest(StoryLog.quest("s3").id)
	s.start("s6")
	_go(SideQuests.BRAZIER + Vector3(1.2, 0, 1.4))
	await _shot("s13_brazier", 1.4)
	w.side._see_boats()
	w.scripted = true
	w.look(SideQuests.BOATS + Vector3(0.5, 0, 0.7), 4.0, 9.0)
	await _shot("s14_boats", 1.8)
