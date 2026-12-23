extends Node
## Stills of the hero in every set and look, side by side, for a look review. Review only.
##   .\tools\godot.ps1 '--' --gear-film --film-dir=C:/some/folder

const T1G := {&"weapon": &"item_t1_weapon_pike", &"helmet": &"arm_t1_guardian_helmet", &"armor": &"arm_t1_guardian_armor", &"boots": &"arm_t1_guardian_boots"}
const T2G := {&"weapon": &"item_t1_weapon_pike", &"helmet": &"arm_t2_guardian_helmet", &"armor": &"arm_t2_guardian_armor", &"boots": &"arm_t2_guardian_boots"}
const T1D := {&"helmet": &"arm_t1_duelist_helmet", &"armor": &"arm_t1_duelist_armor", &"boots": &"arm_t1_duelist_boots"}
const T2D := {&"helmet": &"arm_t2_duelist_helmet", &"armor": &"arm_t2_duelist_armor", &"boots": &"arm_t2_duelist_boots"}
const SHEETS := {
	"gear": [[{}, {}], [T1G, {}], [T2G, {}], [{&"armor": &"arm_sea_gate_bulwark", &"boots": &"arm_t2_guardian_boots"}, {}],
			[T1D, {}], [T2D, {}], [{&"armor": &"arm_tidewalker_haori", &"boots": &"arm_t2_duelist_boots"}, {}]],
	"looks": [[T2G, {&"outfit": &"cos_castaway"}], [{}, {&"outfit": &"cos_dusk_outfit"}], [{}, {&"outfit": &"cos_shrine_keepers_coat"}], [T1D, {&"hat": &"cos_ferry_hat"}],
			[{}, {&"hat": &"cos_woven_rain_kasa"}], [T1G, {&"cape": &"cos_pine_cape"}], [{}, {&"cape": &"cos_dockworker_mantle", &"weapon_skin": &"cos_seam_weapon_skin"}]],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var dir := ProjectSettings.globalize_path("user://gear_film")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--film-dir="):
			dir = a.trim_prefix("--film-dir=")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(0.5).timeout
	get_tree().paused = true
	var view := SubViewport.new()
	view.size = Vector2i(1900, 620)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6b5a72")
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.75
	view.add_child(cam)
	for name: String in SHEETS:
		var row: Array[CharacterVisual] = []
		for i in 7:
			var v := CharacterVisual.new()
			v.process_mode = Node.PROCESS_MODE_ALWAYS
			view.add_child(v)
			v.position.x = (i - 3) * 0.76
			v.set_shield_shown(false)
			v.dress(SHEETS[name][i][0], SHEETS[name][i][1])
			v.set_weapon(&"prop_pike" if SHEETS[name][i][0].has(&"weapon") else &"prop_sword")
			v.set_weapon_drawn(SHEETS[name][i][1].has(&"weapon_skin"))
			row.append(v)
		for side: Array in [["front", 20.0, 12.0], ["back", 200.0, 12.0], ["iso", 35.0, 42.0]]:
			for v in row:
				v.rotation_degrees.y = 180.0 + side[1]
			cam.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-side[2])), Vector3.ZERO)
			cam.position = Vector3(0, 0.62, 0) + cam.basis.z * 6.0
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("%s/%s_%s.png" % [dir, name, side[0]])
		for v in row:
			v.free()
	get_tree().quit()
