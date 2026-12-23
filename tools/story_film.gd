extends Node
## Pictures of Region 1 as the player sees it, in both cameras:
## `tools/godot.ps1 res://scenes/dusk_coast.tscn '--' --story-film [--out=<folder>] [--low] [--only=<name>]`.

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
	get_tree().quit()
