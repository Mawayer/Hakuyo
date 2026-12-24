extends SceneTree
## Puts what build.py made into the game: the drawn cells into region1/land.scn, whose walls, road and marks stay as
## they are, and the maps into region1/coast/.
##     tools/godot.ps1 --headless -s tools/coast/island/pack.gd

const FROM := "res://tools/coast/island/out/"
const LAND := "res://region1/land.scn"
const TO := "res://region1/coast/"
const RECT := Vector4(-8, -232, 320, 240)


func _initialize() -> void:
	var bake := _keep("light", Image.FORMAT_RGB8, false)
	var ground := ShaderMaterial.new()
	ground.shader = load("res://region1/ground.gdshader")
	ground.set_shader_parameter("map", _keep("ground", Image.FORMAT_RGBA8, false))
	ground.set_shader_parameter("bake", bake)
	ground.set_shader_parameter("paint", _keep("paint", Image.FORMAT_RGBA8, true))
	ground.set_shader_parameter("rect", RECT)
	var scenery := ShaderMaterial.new()
	scenery.shader = load("res://region1/scenery.gdshader")
	scenery.set_shader_parameter("atlas", _keep("atlas", Image.FORMAT_RGB8, true, true))
	scenery.set_shader_parameter("bake", bake)
	scenery.set_shader_parameter("rect", RECT)
	var land: Node3D = (load(LAND) as PackedScene).instantiate()
	for n in land.get_children():
		if n.name.begins_with("F_") or n.name.begins_with("A_"):
			land.remove_child(n)
			n.free()
	(land.get_node("Floor_Deep") as MeshInstance3D).mesh.surface_set_material(0, ground)
	_walls(land)
	var table: Array = JSON.parse_string(FileAccess.get_file_as_string(FROM + "cells.json"))
	var file := FileAccess.open(FROM + "cells.bin", FileAccess.READ)
	var tris := {"F": 0, "A": 0}
	for row: Array in table:
		var n := int(row[1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(n * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(n * 12).to_vector3_array()
		var uv := file.get_buffer(n * 8).to_vector2_array()
		var tone := file.get_buffer(n * 4)
		var colors := PackedColorArray()
		colors.resize(n)
		for i in n:
			colors[i] = Color8(tone[i * 4], tone[i * 4 + 1], tone[i * 4 + 2], tone[i * 4 + 3])
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(row[2]) * 4).to_int32_array()
		var kind := str(row[0]).left(1)
		if kind == "A":
			arrays[Mesh.ARRAY_TEX_UV] = uv
		tris[kind] += int(row[2]) / 3
		var mesh := ArrayMesh.new()
		# pieces are stored at half the size; the ground isn't, or hairlines could open between its cells
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, 0 if kind == "F" else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		mesh.surface_set_material(0, ground if kind == "F" else scenery)
		var cell := MeshInstance3D.new()
		cell.name = row[0]
		cell.mesh = mesh
		cell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		land.add_child(cell)
		cell.owner = land
	var pack := PackedScene.new()
	var err := pack.pack(land)
	if err == OK:
		err = ResourceSaver.save(pack, LAND, ResourceSaver.FLAG_COMPRESS)
	print("[pack] %d cells, %d triangles of ground, %d of pieces: %s" % [table.size(), tris.F, tris.A, error_string(err)])
	land.free()
	quit(err)


## The new stones and low pines that he walks round, each a pillar. The island's own walls are not touched.
func _walls(land: Node3D) -> void:
	if land.has_node("Growth"):
		var old := land.get_node("Growth")
		land.remove_child(old)
		old.free()
	var body := StaticBody3D.new()
	body.name = "Growth"
	land.add_child(body)
	body.owner = land
	for w: Array in JSON.parse_string(FileAccess.get_file_as_string(FROM + "walls.json")):
		var shape := CollisionShape3D.new()
		var pillar := CylinderShape3D.new()
		pillar.radius = w[3]
		pillar.height = w[4]
		shape.shape = pillar
		shape.position = Vector3(w[0], w[1] + w[4] * 0.5 - 0.2, w[2])
		body.add_child(shape)
		shape.owner = land


func _keep(id: String, format: Image.Format, smaller: bool, packed := false) -> Texture2D:
	var image := Image.load_from_file(FROM + id + ".png")
	image.convert(format)
	if smaller:
		image.generate_mipmaps()
	if packed and image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC) != OK:
		push_error("[pack] this Godot cannot compress textures")
	var texture := ImageTexture.create_from_image(image)
	var path := TO + id + ".res"
	var err := ResourceSaver.save(texture, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("[pack] %s: %s" % [path, error_string(err)])
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
