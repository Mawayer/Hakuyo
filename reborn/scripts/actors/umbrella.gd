class_name Umbrella
extends Node3D
## The paper umbrella everyone here glides under.

var _top: MeshInstance3D


static func make(col: Color) -> Umbrella:
	var u := Umbrella.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var pale := Color("fff1dc")
	for k in n:
		var c := (col if k % 2 == 0 else pale)
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var rings := [[0.0, 0.42], [0.45, 0.34], [0.82, 0.17], [1.08, -0.02]]
		for j in 3:
			var q := [Vector3(cos(a) * rings[j][0], rings[j][1], sin(a) * rings[j][0]), Vector3(cos(b) * rings[j][0], rings[j][1], sin(b) * rings[j][0]),
					Vector3(cos(a) * rings[j + 1][0], rings[j + 1][1], sin(a) * rings[j + 1][0]), Vector3(cos(b) * rings[j + 1][0], rings[j + 1][1], sin(b) * rings[j + 1][0])]
			var shade := c * (1.0 if j < 2 else 0.86)
			for i: int in [0, 1, 2, 1, 3, 2]:
				st.set_color(Color(shade.r, shade.g, shade.b))
				st.set_normal(Vector3(q[i].x, 0.9, q[i].z).normalized())
				st.add_vertex(q[i])
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 1) / 5.0
		for v: Vector3 in [Vector3(cos(a) * 0.022, 0.44, sin(a) * 0.022), Vector3(cos(b) * 0.022, 0.44, sin(b) * 0.022), Vector3(cos(a) * 0.022, -0.55, sin(a) * 0.022),
				Vector3(cos(b) * 0.022, 0.44, sin(b) * 0.022), Vector3(cos(b) * 0.022, -0.55, sin(b) * 0.022), Vector3(cos(a) * 0.022, -0.55, sin(a) * 0.022)]:
			st.set_color(Color("7a4a2e"))
			st.set_normal(Vector3(v.x, 0, v.z).normalized())
			st.add_vertex(v)
	u._top = MeshInstance3D.new()
	u._top.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/paper.gdshader")
	u._top.mesh.surface_set_material(0, m)
	u._top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.add_child(u._top)
	u.position = Vector3(0.12, 1.98, -0.12)
	return u


func open() -> void:
	_top.scale = Vector3(0.12, 1.3, 0.12)
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_top, "scale", Vector3.ONE, 0.22)
