extends SceneTree
## How much of the hero trees, roofs and rocks hide in the isometric view, all along the coast road (D218).
##
##   tools/godot.ps1 --resolution 960x540 -s tools/coast/hidden_check.gd
##
## Every 0.85 m, a quarter of a second of walking, he is painted one flat colour and photographed twice: as the player
## sees him, and drawn over everything. He counts as hidden where less than half of him shows. Exits 1 when that lasts
## over half a second. Needs a window, and takes about a minute.

const STEP := 0.85  ## m
const PACE := 3.4  ## m/s, outside combat
const SHOWS := 0.5
const LONGEST := 0.5  ## s

var _world: Node
var _hero: Node3D


func _initialize() -> void:
	create_timer(170.0, true, false, true).timeout.connect(func() -> void:
		printerr("[hidden] took too long")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.automated = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	game.story.from_save({})
	game.story.flags = {"class": "guardian", "woke": true}
	change_scene_to_file("res://scenes/dusk_coast.tscn")
	for i in 40:
		await process_frame
	_world = current_scene
	_hero = _world.hero
	_hero.god_mode = true
	_world.camps.paused = true
	_world.rig.set_mode(0, false)
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		if layer.layer >= 0:
			layer.visible = false
	var plain := _paint(false)
	var on_top := _paint(true)
	var parts := _hero.find_children("*", "MeshInstance3D", true, false)
	var path: Path3D = _world.coast.get_node("Island/MainRoad")
	var long := path.curve.get_baked_length()
	var run := 0.0  # m hidden so far without a break
	var worst := 0.0
	var spots := 0
	var hidden := 0
	var least := 1.0
	var m := 0.0
	while m < long:
		var at: Vector3 = _world.ground.on_floor(path.to_global(path.curve.sample_baked(m)) + Vector3.UP * 0.5)
		_hero.global_position = at
		_hero.reset_physics_interpolation()
		for part: MeshInstance3D in parts:
			part.material_override = on_top
		for i in 3:
			_world.rig.global_position = at
			await process_frame
		var all: int = await _count(at)
		for part: MeshInstance3D in parts:
			part.material_override = plain
		_world.rig.global_position = at
		await process_frame
		var seen: int = await _count(at)
		spots += 1
		if all < 100:
			printerr("[hidden] he isn't in the picture at %.0f m" % m)
			quit(2)
			return
		var share := float(seen) / all
		least = minf(least, share)
		if share < SHOWS:
			hidden += 1
			run += STEP
			worst = maxf(worst, run)
			print("[hidden] %.0f m, %s: %.0f%% of him shows" % [m, at.snapped(Vector3.ONE * 0.1), 100.0 * share])
		else:
			run = 0.0
		m += STEP
	var ok := worst / PACE <= LONGEST
	print("[hidden] %s: %d of %d spots, at most %.2f s in a row, at least %.0f%% of him shows" % ["OK" if ok else "FAILED", hidden, spots, worst / PACE, 100.0 * least])
	quit(0 if ok else 1)


func _paint(over_all: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0, 1)
	mat.no_depth_test = over_all
	mat.render_priority = 100 if over_all else 0
	return mat


## Points of his colour in the finished picture, around where he stands.
func _count(at: Vector3) -> int:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var scale := float(picture.get_width()) / root.get_visible_rect().size.x
	var mid := Vector2i(root.get_camera_3d().unproject_position(at + Vector3.UP * 0.6) * scale)
	var n := 0
	for y in range(maxi(mid.y - 60, 0), mini(mid.y + 60, picture.get_height())):
		for x in range(maxi(mid.x - 50, 0), mini(mid.x + 50, picture.get_width())):
			var c := picture.get_pixel(x, y)
			if c.r > 0.6 and c.b > 0.6 and c.g < 0.35:
				n += 1
	return n
