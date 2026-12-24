class_name StoryProps
extends RefCounted
## Small things the quests put on the map, built here from a few boxes each: one mesh, one material,
## coloured at the corners, so each is a single draw.

static var _mat: ShaderMaterial
static var _made := {}


static func _material() -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 n;
void vertex(){ n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment(){
	float l = 0.62 + 0.30 * smoothstep(-0.1, 0.35, dot(n, normalize(vec3(0.45, 0.8, 0.35)))) + 0.12 * step(0.75, n.y);
	ALBEDO = COLOR.rgb * mix(vec3(0.80, 0.74, 0.98), vec3(1.06, 0.98, 0.88), l);
}"""
	return _mat


## One mesh out of boxes: [size, centre, colour, turn in degrees about y, about z].
static func boxes(id: String, parts: Array) -> MeshInstance3D:
	if not _made.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in parts:
			var turn := Basis.from_euler(Vector3(0, deg_to_rad(p[3] if p.size() > 3 else 0.0), deg_to_rad(p[4] if p.size() > 4 else 0.0)))
			var half: Vector3 = p[0] * 0.5
			for side in 6:
				var axis := side / 2
				var n := Vector3.ZERO
				n[axis] = 1.0 if side % 2 == 0 else -1.0
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := n.cross(u)
				for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					st.set_color(Color(p[2]).srgb_to_linear())
					st.set_normal(turn * n)
					st.add_vertex(p[1] + turn * ((n + u * c.x + v * c.y) * half))
		st.set_material(_material())
		_made[id] = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _made[id]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func crate() -> Node3D:
	return boxes("crate", [[Vector3(.62, .5, .5), Vector3(0, .25, 0), "a06f47"], [Vector3(.66, .08, .54), Vector3(0, .1, 0), "6d4730"],
			[Vector3(.66, .08, .54), Vector3(0, .42, 0), "6d4730"], [Vector3(.2, .16, .02), Vector3(0, .27, .262), "3f6f86"]])


static func paper() -> Node3D:
	return boxes("paper", [[Vector3(.34, .012, .24), Vector3(0, .03, 0), "f1e2c0", 14], [Vector3(.02, .014, .24), Vector3(-.13, .032, .03), "4a6fae", 14]])


static func bell() -> Node3D:
	return boxes("bell", [[Vector3(.13, .1, .13), Vector3(0, .1, 0), "e0a94c"], [Vector3(.18, .035, .18), Vector3(0, .045, 0), "c98b35"],
			[Vector3(.03, .07, .03), Vector3(0, .18, 0), "b23a3a"]])


static func shard() -> Node3D:
	return boxes("shard", [[Vector3(.16, .03, .1), Vector3(0, .03, 0), "b98445", 20], [Vector3(.08, .03, .08), Vector3(.1, .035, .05), "8b5f34", 50]])


static func ash() -> Node3D:
	return boxes("ash", [[Vector3(1.3, .012, .16), Vector3(0, .012, .56), "5a5064"], [Vector3(1.3, .012, .16), Vector3(0, .012, -.56), "5a5064"],
			[Vector3(.16, .012, 1.3), Vector3(.56, .013, 0), "5a5064"], [Vector3(.16, .012, 1.3), Vector3(-.56, .013, 0), "5a5064"],
			[Vector3(.4, .02, .4), Vector3(0, .014, 0), "8f7fb0", 45]])


static func brazier() -> Node3D:
	return boxes("brazier", [[Vector3(.12, .62, .12), Vector3(.2, .31, .2), "4c4152"], [Vector3(.12, .62, .12), Vector3(-.2, .31, .2), "4c4152"],
			[Vector3(.12, .62, .12), Vector3(0, .31, -.24), "4c4152"], [Vector3(.78, .2, .78), Vector3(0, .7, 0), "6f5a62"],
			[Vector3(.6, .06, .6), Vector3(0, .81, 0), "2c2433"]])


static func trail_lantern() -> Node3D:
	return boxes("trail_lantern", [[Vector3(.62, .16, .62), Vector3(0, .08, 0), "8b8794"], [Vector3(.24, .74, .24), Vector3(0, .5, 0), "9c98a4"],
			[Vector3(.56, .1, .56), Vector3(0, .9, 0), "8b8794"], [Vector3(.36, .34, .36), Vector3(0, 1.12, 0), "4b4353"],
			[Vector3(.07, .36, .07), Vector3(.17, 1.12, .17), "9c98a4"], [Vector3(.07, .36, .07), Vector3(-.17, 1.12, .17), "9c98a4"],
			[Vector3(.07, .36, .07), Vector3(.17, 1.12, -.17), "9c98a4"], [Vector3(.07, .36, .07), Vector3(-.17, 1.12, -.17), "9c98a4"],
			[Vector3(.8, .1, .8), Vector3(0, 1.34, 0), "77727f"], [Vector3(.5, .1, .5), Vector3(0, 1.43, 0), "8b8794"], [Vector3(.16, .12, .16), Vector3(0, 1.53, 0), "9c98a4"]])


static func post() -> Node3D:
	return boxes("post", [[Vector3(.1, 1.1, .1), Vector3(0, .55, 0), "6a4836"], [Vector3(.2, .22, .2), Vector3(0, 1.14, 0), "3c3342"], [Vector3(.26, .05, .26), Vector3(0, 1.28, 0), "6a4836"]])


static func boat(broken := false) -> Node3D:
	var wood := "7d5a44" if not broken else "8d6648"
	return boxes("boat", [[Vector3(2.5, .1, .8), Vector3(0, .12, 0), "5b4034"], [Vector3(2.5, .38, .09), Vector3(0, .32, .42), wood], [Vector3(2.5, .38, .09), Vector3(0, .32, -.42), wood],
			[Vector3(.62, .42, .09), Vector3(1.48, .36, .22), wood, 36], [Vector3(.62, .42, .09), Vector3(1.48, .36, -.22), wood, -36], [Vector3(.09, .38, .84), Vector3(-1.25, .32, 0), wood],
			[Vector3(.12, .5, .12), Vector3(1.72, .44, 0), "c9a060"], [Vector3(.3, .06, .84), Vector3(-.45, .44, 0), "a07a56"], [Vector3(.3, .06, .84), Vector3(.45, .44, 0), "a07a56"]])


## Yuzu's cloth and the grey shirt on the walkers' rope.
static func wash_line() -> Node3D:
	return boxes("wash_line", [[Vector3(.09, 1.9, .09), Vector3(-1.9, .95, 0), "6a4836"], [Vector3(.09, 1.9, .09), Vector3(1.9, .95, 0), "6a4836"], [Vector3(3.8, .025, .025), Vector3(0, 1.72, 0), "c9b18a"],
			[Vector3(.5, .62, .02), Vector3(-1.35, 1.4, 0), "c8bca6"], [Vector3(.42, .5, .02), Vector3(1.45, 1.46, 0), "a5525a"]])


static func cloth() -> Node3D:
	return boxes("cloth", [[Vector3(1.05, .95, .025), Vector3(-.4, 1.24, 0), "35508e"], [Vector3(1.05, .07, .03), Vector3(-.4, .95, 0), "dfe6f0"], [Vector3(1.05, .05, .03), Vector3(-.4, 1.12, 0), "9fb6dc"],
			[Vector3(.05, .12, .06), Vector3(-.85, 1.72, 0), "e6c27c"], [Vector3(.05, .12, .06), Vector3(-.4, 1.72, 0), "e6c27c"], [Vector3(.05, .12, .06), Vector3(.05, 1.72, 0), "e6c27c"]])


static func shirt() -> Node3D:
	return boxes("shirt", [[Vector3(.62, .86, .03), Vector3(.75, 1.26, 0), "85858d"], [Vector3(.24, .66, .03), Vector3(.34, 1.36, 0), "7b7b84", 0, -10], [Vector3(.24, .66, .03), Vector3(1.16, 1.36, 0), "7b7b84", 0, 10],
			[Vector3(.2, .05, .035), Vector3(.32, 1.24, 0), "c9c4b4"], [Vector3(.2, .05, .035), Vector3(1.18, 1.24, 0), "c9c4b4"]])


static func chest(open := false) -> Node3D:
	var lid := [Vector3(.98, .22, .66), Vector3(0, .62, 0), "8a5a38"] if not open else [Vector3(.98, .66, .16), Vector3(0, .84, -.36), "8a5a38"]
	return boxes("chest_open" if open else "chest", [[Vector3(.94, .5, .62), Vector3(0, .25, 0), "744a30"], lid, [Vector3(.1, .54, .67), Vector3(.3, .27, 0), "d8a24e"],
			[Vector3(.1, .54, .67), Vector3(-.3, .27, 0), "d8a24e"], [Vector3(.16, .16, .06), Vector3(0, .46, .33), "f0c878"]])


static func cup() -> Node3D:
	return boxes("cup", [[Vector3(.09, .09, .09), Vector3(-.09, .045, 0), "cfd9d2"], [Vector3(.09, .09, .09), Vector3(.09, .045, .02), "e7ddc4"]])


## A soft round light facing the camera, one draw each.
static func glow(color: Color, size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := ShaderMaterial.new()
	m.shader = preload("res://npcs/halo.gdshader")
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strength", 0.6)
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## A woman seen from behind: a long cloak, dark hair, and on one of them the crimson scarf.
static func woman(scarf: bool) -> Node3D:
	var out := Node3D.new()
	for part: Array in [[0.12, 0.34, 0.95, 0.475, "3a4468" if scarf else "5a5570"], [0.17, 0.17, 0.3, 1.1, "241f2e"], [0.13, 0.19, 0.12, 0.93, "b8323a" if scarf else "6d667e"]]:
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		c.radial_segments = 10
		c.rings = 1
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(part[4])
		c.material = m
		var n := MeshInstance3D.new()
		n.mesh = c
		n.position.y = part[3]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(n)
	if scarf:
		var tail := boxes("scarf_tail", [[Vector3(.12, .5, .03), Vector3(.07, .68, -.27), "b8323a", 0, 6]])
		out.add_child(tail)
	return out


## The great torii at the back of the Sea-Gate, the beam, and the rope he holds.
static func torii() -> Node3D:
	return boxes("torii", [[Vector3(.5, 4.6, .5), Vector3(-2.6, 2.3, 0), "93333a"], [Vector3(.5, 4.6, .5), Vector3(2.6, 2.3, 0), "93333a"], [Vector3(7.0, .5, .62), Vector3(0, 4.7, 0), "93333a"],
			[Vector3(7.7, .2, .8), Vector3(0, 5.04, 0), "2f2838"], [Vector3(5.6, .32, .4), Vector3(0, 3.75, 0), "93333a"], [Vector3(.7, .3, .7), Vector3(-2.6, .15, 0), "4b4353"], [Vector3(.7, .3, .7), Vector3(2.6, .15, 0), "4b4353"]])


## Three pegs on a board: a bell-rope's end, a jade leaf, and a snag of crimson thread (Tide Cave's shrine).
static func hooks() -> Node3D:
	return boxes("hooks", [[Vector3(.1, 1.5, .1), Vector3(-.62, .75, 0), "b98a68"], [Vector3(.1, 1.5, .1), Vector3(.62, .75, 0), "b98a68"], [Vector3(1.5, .26, .07), Vector3(0, 1.3, 0), "e2766c"],
			[Vector3(1.6, .06, .16), Vector3(0, 1.46, 0), "7d7690"], [Vector3(.05, .05, .16), Vector3(-.42, 1.3, .1), "ffd98a"], [Vector3(.05, .05, .16), Vector3(0, 1.3, .1), "ffd98a"], [Vector3(.05, .05, .16), Vector3(.42, 1.3, .1), "ffd98a"],
			[Vector3(.07, .5, .07), Vector3(-.42, 1.04, .13), "fff0cc"], [Vector3(.12, .12, .12), Vector3(-.42, .76, .13), "e8cf9c"],
			[Vector3(.15, .15, .03), Vector3(0, 1.14, .14), "a8ffd8", 0, 45], [Vector3(.02, .12, .02), Vector3(0, 1.26, .14), "7fd8b4"],
			[Vector3(.02, .2, .02), Vector3(.42, 1.2, .14), "ff6a6a", 0, 14], [Vector3(.02, .13, .02), Vector3(.45, 1.22, .15), "ff6a6a", 0, -24]])


static func rope() -> Node3D:
	return boxes("rope", [[Vector3(.09, 3.6, .09), Vector3(0, 1.8, 0), "d9c49a"], [Vector3(.2, .3, .2), Vector3(0, .25, 0), "b8323a"]])
