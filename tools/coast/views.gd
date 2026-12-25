extends SceneTree
## Photographs the Dusk Coast from the same places in both cameras, for before and after, and counts what each view draws.
##
##   tools/godot.ps1 -s tools/coast/views.gd '--' --out=<folder> [--only=wreck,haru] [--low] [--size=1600x900] [--dark]
##
## Every lantern burns (--dark: none does), the camps sleep and the HUD is off. Needs a window; about half a minute.

## Where he stands, and which way the view over the shoulder looks (degrees; 0 is north).
const SPOTS := {
	"wreck": [Vector3(43.6, 0.9, -26.0), 103.0], "wreck_sea": [Vector3(44.0, 0.9, -21.0), 172.0], "village": [Vector3(86.0, 1.5, -32.0), -51.0],
	"harbour": [Vector3(108.0, 1.5, -42.0), -86.0], "hub_shrine": [Vector3(112.0, 1.5, -28.0), -90.0], "meadow": [Vector3(60.0, 2.1, -63.0), 0.0],
	"cove": [Vector3(104.0, 1.5, -65.0), -21.0], "steps": [Vector3(92.0, 8.5, -126.0), 0.0], "shrine": [Vector3(92.0, 12.5, -140.0), 0.0],
	"west_arch": [Vector3(41.0, 12.5, -155.0), 90.0], "forest": [Vector3(130.0, 12.5, -151.0), -66.0], "stones": [Vector3(189.0, 12.5, -158.0), -90.0],
	"headland": [Vector3(283.0, 12.5, -192.0), -27.0], "terraces": [Vector3(249.0, 7.2, -129.0), 180.0], "summoner": [Vector3(251.0, 8.5, -141.0), -90.0],
	"quay": [Vector3(252.0, 1.53, -93.0), -68.0], "gate": [Vector3(246.0, 1.53, -91.0), -92.0], "pier": [Vector3(249.0, 1.53, -81.0), -169.0],
}

var _out := "user://views"
var _only := PackedStringArray()
var _size := Vector2i(1600, 900)
var _quality := 1
var _dark := false


func _initialize() -> void:
	create_timer(150.0, true, false, true).timeout.connect(func() -> void:
		printerr("[views] took too long")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var v := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out": _out = v
			"--only": _only = v.split(",")
			"--low": _quality = 0
			"--dark": _dark = true
			"--size": _size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(_out)
	var game: Node = root.get_node("Game")
	game.automated = true
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(_size)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	game.story.from_save({})
	game.story.flags = {"class": "guardian", "woke": true}
	if not _dark:
		for id: String in ["L1", "L2", "L3", "T1", "T2", "T3"]:
			game.story.flags["lit_" + id] = true
	change_scene_to_file("res://scenes/dusk_coast.tscn")
	for i in 40:
		await process_frame
	game.set_quality(_quality)
	var world: Node = current_scene
	var hero: Node3D = world.hero
	hero.god_mode = true
	world.camps.paused = true
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		if layer.layer >= 0:
			layer.visible = false
	var most := [[0, 0], [0, 0]]
	for spot: String in SPOTS:
		if not _only.is_empty() and spot not in _only:
			continue
		for ots in 2:
			world.rig.set_mode(ots, false)
			hero.global_position = world.ground.on_floor(SPOTS[spot][0] + Vector3.UP * 0.5)
			hero.reset_physics_interpolation()
			world.rig.arrive()
			world.rig.ots_yaw = deg_to_rad(SPOTS[spot][1])
			await create_timer(0.5, true, false, true).timeout
			world.rig.ots_yaw = deg_to_rad(SPOTS[spot][1])
			await create_timer(0.12, true, false, true).timeout
			await RenderingServer.frame_post_draw
			var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var tris := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			most[ots] = [maxi(most[ots][0], draws), maxi(most[ots][1], tris)]
			root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, spot, "ots" if ots else "iso"], 0.93)
			print("[views] %s %s: %d draws, %d triangles" % [spot, "ots" if ots else "iso", draws, tris])
	print("[views] done. Most, isometric: %d draws, %d triangles; over the shoulder: %d draws, %d triangles; %.0f MB on the graphics card" % [
			most[0][0], most[0][1], most[1][0], most[1][1], Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
	quit()
