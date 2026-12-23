extends SceneTree
# Rasterizes icons.cjs's SVGs into the item icon atlas. See that file.
const ATLAS := "res://assets/ui/items41/atlas.png"
const CELLS := {"stormfork": Vector2i(1092, 1092), "cinder_gale": Vector2i(1228, 1092),
		"tidecrest": Vector2i(1092, 684), "shrine_pike": Vector2i(1228, 684), "dawnbell_kite": Vector2i(684, 820)}


func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(ATLAS))
	for id: String in CELLS:
		var icon := Image.new()
		icon.load_svg_from_string(FileAccess.get_file_as_string(folder.path_join(id + ".svg")), 4.0)
		icon.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		icon.convert(atlas.get_format())
		atlas.blit_rect(icon, Rect2i(0, 0, 128, 128), CELLS[id])
	atlas.save_png(ProjectSettings.globalize_path(ATLAS))
	quit()
