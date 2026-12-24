extends SceneTree
## Measures every character and prop model and checks it against docs/PERF_BUDGET.md.
##
##   godot --headless --path . -s tools/perf/model_report.gd
##
## Run it from a worktree whose assets are imported. Exit code 1 if any model is over a cap.
## The caps below are the ones in docs/PERF_BUDGET.md: change both together.

const CLASSES := {
	"hero": {"tris": 12000, "verts": 14000, "tex": 1024, "materials": 1, "bones": 24, "file_mb": 8.0, "clips": 60},
	"monster": {"tris": 8000, "verts": 10000, "tex": 1024, "materials": 1, "bones": 24, "file_mb": 3.0, "clips": 10},
	"boss": {"tris": 12000, "verts": 14000, "tex": 1024, "materials": 1, "bones": 24, "file_mb": 4.0, "clips": 10},
	"npc": {"tris": 10000, "verts": 12000, "tex": 1024, "materials": 1, "bones": 24, "file_mb": 3.5, "clips": 6},
	"prop": {"tris": 2500, "verts": 3000, "tex": 512, "materials": 1, "bones": 0, "file_mb": 1.0, "clips": 0},
	"armor_prop": {"tris": 1200, "verts": 3000, "tex": 512, "materials": 1, "bones": 0, "file_mb": 1.0, "clips": 0},
	"armor_fit": {"tris": 1200, "verts": 3000, "tex": 512, "materials": 1, "bones": 24, "file_mb": 1.0, "clips": 0},
}
## Models whose class the folder name alone doesn't give. Unlisted characters count as "monster".
const CLASS_OF := {
	"hero": "hero", "boss_dungeon_1": "boss", "boss_bell_warden": "boss", "shrine_maiden": "npc", "old_haru": "npc",
	"sword": "prop", "buckler": "prop",
}
## Weapons the hero holds may use 1024 px (they are seen close, one copy each).
const TEX_EXCEPTIONS := {"sword": 1024, "buckler": 1024}


func _init() -> void:
	var over := 0
	print("model | class | tris | verts | surfaces | materials | textures (GPU MB) | bones | clips (s) | files MB | verdict")
	for folder in ["res://assets/characters", "res://assets/props"]:
		for sub in DirAccess.get_directories_at(folder):
			var path := "%s/%s/%s.glb" % [folder, sub, sub]
			if FileAccess.file_exists(path):
				over += _report(sub, "%s/%s" % [folder, sub], path, folder.ends_with("props"))
	print("%d model(s) over budget" % over)
	quit(1 if over > 0 else 0)


func _report(id: String, dir: String, path: String, is_prop: bool) -> int:
	var worn := id.begins_with("cos_") or id.begins_with("hlm_") or id.contains("_pad_") or id.begins_with("guard_pad")
	var cls: String = CLASS_OF.get(id, ("armor_fit" if id.begins_with("fit_") or id.begins_with("glv_") else "armor_prop" if worn else "prop") if is_prop else "monster")
	var caps: Dictionary = CLASSES[cls]
	var scene := load(path) as PackedScene
	if scene == null:
		print("%s | FAILED TO LOAD" % id)
		return 1
	var n := scene.instantiate()
	var tris := 0
	var verts := 0
	var surfaces := 0
	var materials := {}
	var textures := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).ends_with("_under_cape"):
			continue  # worn instead of the first mesh, never with it
		for s in mi.mesh.get_surface_count():
			surfaces += 1
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: int = a[Mesh.ARRAY_VERTEX].size()
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			verts += v
			tris += (idx.size() if idx != null and idx.size() > 0 else v) / 3
			var m: Material = mi.mesh.surface_get_material(s)
			if m:
				materials[m] = true
			if m is BaseMaterial3D:
				for p in BaseMaterial3D.TEXTURE_MAX:
					var t: Texture2D = m.get_texture(p)
					if t:
						textures[t] = true
	var tex_text := []
	var tex_px := 0
	for t: Texture2D in textures:
		var img := t.get_image()
		tex_px = maxi(tex_px, maxi(t.get_width(), t.get_height()))
		tex_text.append("%dx%d (%.1f)" % [t.get_width(), t.get_height(), img.get_data().size() / 1048576.0])
	var bones := 0
	for sk in n.find_children("*", "Skeleton3D", true, false):
		bones += sk.get_bone_count()
	var clips := 0
	var seconds := 0.0
	for ap in n.find_children("*", "AnimationPlayer", true, false):
		for an in ap.get_animation_list():
			clips += 1
			seconds += ap.get_animation(an).length
	n.free()
	# the model, the textures Godot extracted from it, and hand-made clips (.res) beside it
	var bytes := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb") or f.ends_with(".png") or f.ends_with(".res"):
			bytes += FileAccess.open(dir + "/" + f, FileAccess.READ).get_length()
	var mb := bytes / 1048576.0

	var fail := []
	var values := {"tris": tris, "verts": verts, "materials": materials.size(), "bones": bones,
		"clips": clips, "file_mb": snappedf(mb, 0.1)}
	for k in values:
		if values[k] > caps[k]:
			fail.append("%s %s > %s" % [k, values[k], caps[k]])
	var tex_cap: int = TEX_EXCEPTIONS.get(id, caps.tex)
	if tex_px > tex_cap:
		fail.append("texture %d > %d" % [tex_px, tex_cap])
	print("%s | %s | %d | %d | %d | %d | %s | %d | %d (%.0f) | %.1f | %s" % [id, cls, tris, verts, surfaces,
		materials.size(), ", ".join(tex_text), bones, clips, seconds, mb,
		"ok" if fail.is_empty() else "OVER: " + "; ".join(fail)])
	return 0 if fail.is_empty() else 1
