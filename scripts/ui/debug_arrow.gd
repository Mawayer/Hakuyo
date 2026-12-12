extends MeshInstance3D
## Flat arrow on the floor showing an actor's LOGICAL facing (-Z). Toggled by F2.
## If the model faces another way than this arrow, fix facing_offset_deg in assets.cfg.

@export var color := Color(0.2, 1.0, 0.4)
@export var length := 0.9


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.06
	var head := 0.25
	var shaft := length - head
	# shaft
	for v in [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, 0, -shaft),
			Vector3(-w, 0, 0), Vector3(w, 0, -shaft), Vector3(-w, 0, -shaft)]:
		st.add_vertex(v)
	# head
	for v in [Vector3(-w * 3.0, 0, -shaft), Vector3(w * 3.0, 0, -shaft), Vector3(0, 0, -length)]:
		st.add_vertex(v)
	mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = 50
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = 0.04
	visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void: visible = on)
