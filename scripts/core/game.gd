extends Node
## Global game services (autoload "Game"):
## tuning access + live reload, quality presets, render-scale cap, pause,
## debug toggles, screenshots, perf overlay, shared toon/outline materials.

signal tuning_reloaded
signal debug_draw_changed(enabled: bool)
signal quality_changed(quality: int)
## A short on-screen note (the HUD shows it for a moment), e.g. after a quick-tune key.
signal note_posted(text: String)

enum Quality { LOW, MEDIUM }

const TUNING_PATH := "res://config/tuning.tres"
const SCREENSHOT_DIR := "user://screenshots"
const Equipment := preload("res://scripts/core/equipment.gd")
const TOON_SHADER := preload("res://shaders/toon.gdshader")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")

var tuning: CombatTuning
var quality := Quality.MEDIUM
var debug_draw := false
## True when launched for automated capture/benchmark: no focus-loss pause.
var automated := false
## True in the Unwritten Crossing trial (`--crossing`); false in the classic combat arena, the default.
var crossing := false
## The old controls: the mouse aims attacks and skills (F10 or --mouse-aim). Off, the hero faces
## the WASD direction only. The tools that aim the hero through aim_override turn it on.
var mouse_facing := false
## Hybrid (the default, with mouse_facing off): a skill turns the hero to the cursor as it
## is cast. Off: skills go the facing way too (WASD only).
var cast_to_cursor := true

## Set by a tool that loads the arena itself and needs the sword-and-buckler hero (stress_test.gd).
var legacy := false

## True where the arena runs the test classes (1 / 2 / 3: fists, Lancer, Swordsman). The Crossing,
## `--legacy` and the tests and tools built on the sword-and-buckler hero keep that loadout.
func class_mode() -> bool:
	if crossing or legacy:
		return false
	for arg in OS.get_cmdline_user_args():
		if arg in ["--legacy", "--autotest", "--qa", "--lab", "--bake-moves", "--measure-hits", "--gait-check",
				"--benchmark", "--autopilot"]:
			return false
	return true

## The class the arena starts on in class mode: 1 fists (default), 2 Lancer (`--pike`), 3 Swordsman.
var start_class := 1

## Stats edited in the arena panel (F3): slot -> {stat: value}. Memory only, so it lasts
## until the game closes, across restarts.
var arena_stats := {}
var arena_stats_open := false
## The story hero's gear: nothing at a new game (D82), filled by grant_item(). Memory only
## until there is a save game.
var story_gear := Equipment.new()
## The combat arena's own gear (D81): both equipped, and nothing done here reaches the story.
var arena_gear := Equipment.new()
var _mouse_blockers := {}

var outline_material: ShaderMaterial
var _toon_materials: Array[WeakRef] = []

var _cli_screenshot_path := ""
var _cli_screenshot_delay := 1.5

var _overlay_layer: CanvasLayer
var _perf_label: Label
var _pause_panel: Control
var _perf_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The classic combat arena is the default. The Crossing trial is opt-in (`--crossing`, or its probe).
	for arg in OS.get_cmdline_user_args():
		if arg in ["--crossing", "--probe-trial", "--trial-check"]:
			crossing = true
	# The test and tooling modes always run the unmodified arena.
	for arg in OS.get_cmdline_user_args():
		if arg in ["--classic", "--lab", "--autotest", "--qa", "--bake-moves", "--measure-hits", "--gait-check", "--arena-stats"]:
			crossing = false
	if crossing:
		quality = Quality.LOW
	for arg in OS.get_cmdline_user_args():
		if arg in ["--mouse-aim", "--autotest", "--qa", "--measure-hits", "--gait-check", "--benchmark", "--autopilot",
				"--probe-trial", "--trial-check"]:
			mouse_facing = true
	_load_tuning()
	arena_gear.grant(Equipment.SWORD)
	if class_mode():
		arena_gear.grant(Equipment.PIKE, false)  # the Lancer's weapon (switch_class equips it)
	arena_gear.grant(Equipment.BUCKLER)
	outline_material = ShaderMaterial.new()
	outline_material.shader = OUTLINE_SHADER
	_build_overlay()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			_cli_screenshot_path = arg.get_slice("=", 1)
			automated = true
		elif arg.begins_with("--screenshot-delay="):
			_cli_screenshot_delay = float(arg.get_slice("=", 1))
		elif arg == "--low":
			quality = Quality.LOW
		elif arg == "--pike":  # the arena starts on the Lancer (pike and shield) instead of fists
			start_class = 2
		elif arg == "--debug":
			debug_draw = true
		elif arg == "--benchmark" or arg == "--autopilot":
			automated = true
			var bm: Node = load("res://scripts/core/benchmark.gd").new()
			bm.set("measure", arg == "--benchmark")
			add_child.call_deferred(bm)
		elif arg in ["--class-check", "--class-film", "--core-check", "--view-check"]:
			automated = true
			var runner := "res://tools/%s.gd" % arg.trim_prefix("--").replace("-", "_")
			add_child.call_deferred(load(runner).new())
		elif arg == "--measure-hits" or arg == "--gait-check":
			automated = true
			add_child.call_deferred(load("res://scripts/core/measure_hits.gd").new())
		elif arg == "--bake-moves":
			automated = true
			add_child.call_deferred(load("res://tools/pose_baker.gd").new())
		elif arg == "--qa":
			automated = true
			add_child.call_deferred(load("res://scripts/core/qa_run.gd").new())
		elif arg == "--probe-trial" and crossing:
			automated = true
			add_child.call_deferred(load("res://tools/crossing_checks.gd").new())
		elif arg == "--autotest":
			automated = true
			var at: Node = load("res://scripts/core/autotest.gd").new()
			add_child.call_deferred(at)
	get_tree().root.size_changed.connect(_apply_render_scale)
	_apply_quality()
	if _cli_screenshot_path != "":
		_take_cli_screenshot.call_deferred()


# ---------------------------------------------------------------- tuning
func _load_tuning() -> void:
	var res := ResourceLoader.load(TUNING_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res is CombatTuning:
		tuning = res
	else:
		push_warning("[Game] %s missing or invalid - using defaults." % TUNING_PATH)
		tuning = CombatTuning.new()


func reload_tuning() -> void:
	_load_tuning()
	_apply_quality()
	tuning_reloaded.emit()
	print("[Game] tuning.tres reloaded")


# ---------------------------------------------------------------- materials
## Creates a per-actor toon material. Flash/dissolve are per-instance uniforms.
func make_toon_material(albedo: Texture2D = null, color := Color.WHITE) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON_SHADER
	mat.set_shader_parameter("albedo_color", color)
	if albedo:
		mat.set_shader_parameter("albedo_texture", albedo)
	mat.next_pass = outline_material if quality != Quality.LOW else null
	_toon_materials.append(weakref(mat))
	return mat


# ---------------------------------------------------------------- quality
func set_quality(q: int) -> void:
	quality = q
	_apply_quality()
	quality_changed.emit(quality)


func _apply_quality() -> void:
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == Quality.LOW else Viewport.MSAA_2X
	var alive: Array[WeakRef] = []
	for w in _toon_materials:
		var mat := w.get_ref() as ShaderMaterial
		if mat:
			mat.next_pass = outline_material if quality != Quality.LOW else null
			alive.append(w)
	_toon_materials = alive
	_apply_render_scale()


func _apply_render_scale() -> void:
	var vp := get_viewport()
	var win_h := float(maxi(DisplayServer.window_get_size().y, 1))
	var cap := clampf(float(tuning.max_render_height) / win_h, 0.25, 1.0)
	var factor := tuning.low_render_scale if quality == Quality.LOW else 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(minf(cap, 1.0) * factor, 0.25, 1.0)


func quality_name() -> String:
	return "Low" if quality == Quality.LOW else "Medium"


# ---------------------------------------------------------------- gear
## The gear in use where the hero is now. The hero picks a change up on his next free tick.
func gear() -> Equipment:
	return arena_gear if get_tree().get_first_node_in_group("combat_arena") else story_gear


## A weapon (the sword or the pike) is equipped. The name is older than the pike.
func has_sword() -> bool:
	return gear().item_in(Equipment.WEAPON) != &""


## The equipped weapon's prop section in assets.cfg (prop_sword, prop_pike), or &"".
func weapon_prop() -> StringName:
	return Equipment.PROP_OF.get(gear().item_in(Equipment.WEAPON), &"")


func has_shield() -> bool:
	return gear().item_in(Equipment.SHIELD) != &""


## For a story quest: gives the item and, the first time, equips it.
func grant_item(id: StringName) -> void:
	story_gear.grant(id)


## The I screen's equip: puts an owned item in its slot. Equipping a weapon also ends a
## punches-only attack set left by a tool, so the hero fights with it at once (the sword
## used to stay on his back after the old Q fists switch: Dec 15 playtest).
func equip_item(id: StringName) -> bool:
	if not gear().equip(id):
		return false
	if Equipment.PROP_OF.has(id):
		tuning.attack_set = "sword"
		_sync_lab()
	return true


## A new game: nothing owned, both slots empty.
func reset_story_gear() -> void:
	story_gear = Equipment.new()


# ---------------------------------------------------------------- input
## A UI panel under the mouse claims the mouse buttons, so clicking it doesn't attack.
func register_mouse_blocker(id: StringName, blocked: bool) -> void:
	if blocked:
		_mouse_blockers[id] = true
	else:
		_mouse_blockers.erase(id)


func is_mouse_locked() -> bool:
	return not _mouse_blockers.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("restart"):
		var hero := get_tree().get_first_node_in_group("hero")
		if hero and hero.state == hero.State.DEAD:
			restart()
			return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if crossing and key.physical_keycode in [KEY_F1, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		return
	match key.physical_keycode:
		KEY_F1:
			var lab := get_tree().get_first_node_in_group("movement_lab")
			if lab:
				lab.toggle()
		KEY_F2:
			debug_draw = not debug_draw
			debug_draw_changed.emit(debug_draw)
		KEY_F3:
			# the combat arena and the Crossing trial have the stats panel (with its own perf lines); elsewhere read-only perf
			var panel := get_tree().get_first_node_in_group("arena_stats_panel")
			if panel:
				_perf_label.visible = false
				panel.toggle()
			else:
				_perf_label.visible = not _perf_label.visible
		KEY_F4:
			set_quality(Quality.MEDIUM if quality == Quality.LOW else Quality.LOW)
		KEY_F6:
			reload_tuning()
		KEY_F7:
			for m in get_tree().get_nodes_in_group("enemy"):
				m.passive = not m.passive
				print("[Game] monster passive: %s" % m.passive)
		KEY_F8:
			var hero := get_tree().get_first_node_in_group("hero")
			if hero:
				hero.god_mode = not hero.god_mode
				print("[Game] god mode: %s" % hero.god_mode)
		KEY_F9:
			for m in get_tree().get_nodes_in_group("enemy"):
				m.respawn()
		KEY_F10:
			cycle_aim_mode()
		KEY_F11:
			_toggle_fullscreen()
		KEY_F12:
			save_screenshot()
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var step := 0.1 if key.physical_keycode == KEY_BRACKETRIGHT else -0.1
			tuning.move_speed = snappedf(clampf(tuning.move_speed + step, 1.0, 6.0), 0.05)
			_sync_lab()
			note_posted.emit("Move speed %.2f m/s   ( [ slower  ] faster;  F1 > Save keeps it )" % tuning.move_speed)


func _sync_lab() -> void:
	var lab := get_tree().get_first_node_in_group("movement_lab")
	if lab and lab.has_method("_sync_from_tuning"):
		lab._sync_from_tuning()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not automated:
		Controls.release_all()
		set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Engine.time_scale = 1.0


# ---------------------------------------------------------------- restart
func restart() -> void:
	TimeManager.clear_all()
	set_paused(false)
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- pause
func is_pause_shown() -> bool:
	return _pause_panel.visible


func toggle_pause() -> void:
	set_paused(not get_tree().paused)


func set_paused(p: bool) -> void:
	get_tree().paused = p
	_pause_panel.visible = p
	if p:
		Controls.release_all()


# ---------------------------------------------------------------- overlay
func _build_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_perf_label = Label.new()
	_perf_label.position = Vector2(1500, 20)
	_perf_label.size = Vector2(400, 160)
	_perf_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ls := LabelSettings.new()
	ls.font_size = 22
	ls.font_color = Color(1, 1, 1)
	ls.outline_size = 6
	ls.outline_color = Color(0.1, 0.05, 0.15, 0.9)
	_perf_label.label_settings = ls
	_perf_label.visible = false
	_overlay_layer.add_child(_perf_label)

	_pause_panel = ColorRect.new()
	(_pause_panel as ColorRect).color = Color(0.12, 0.08, 0.2, 0.45)
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pl := Label.new()
	pl.text = "PAUSED\nEsc to resume"
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pls := LabelSettings.new()
	pls.font_size = 56
	pls.outline_size = 10
	pls.outline_color = Color(0.15, 0.08, 0.2)
	pl.label_settings = pls
	_pause_panel.add_child(pl)
	_pause_panel.visible = false
	_overlay_layer.add_child(_pause_panel)


func _process(delta: float) -> void:
	if not _perf_label.visible:
		return
	_perf_timer -= delta / maxf(Engine.time_scale, 0.001)
	if _perf_timer > 0.0:
		return
	_perf_timer = 0.25
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var frame_ms := 1000.0 / maxf(fps, 1.0)
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_perf_label.text = "%d FPS  (%.1f ms)\ndraw calls %d\ntriangles %d\nquality %s  scale %.2f" % [
		fps, frame_ms, draws, tris, quality_name(), get_viewport().scaling_3d_scale]


# ---------------------------------------------------------------- screenshots
func _take_cli_screenshot() -> void:
	await get_tree().create_timer(_cli_screenshot_delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var err := save_screenshot(_cli_screenshot_path)
	print("[Game] CLI screenshot -> %s (err %d)" % [_cli_screenshot_path, err])
	Engine.time_scale = 1.0
	get_tree().quit(0 if err == OK else 1)


## F10: hybrid -> WASD only -> full mouse aim -> hybrid.
func cycle_aim_mode() -> void:
	if mouse_facing:
		mouse_facing = false
		cast_to_cursor = true
		note_posted.emit("Aim: hybrid (WASD faces, skills go to the cursor)")
	elif cast_to_cursor:
		cast_to_cursor = false
		note_posted.emit("Aim: WASD only")
	else:
		mouse_facing = true
		note_posted.emit("Aim: full mouse (old controls)")


func save_screenshot(path: String = "") -> Error:
	var img := get_viewport().get_texture().get_image()
	if path == "":
		DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		path = "%s/shot_%s.png" % [SCREENSHOT_DIR, stamp]
	else:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	if err == OK:
		print("[Game] Screenshot saved: %s" % ProjectSettings.globalize_path(path))
	return err


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
