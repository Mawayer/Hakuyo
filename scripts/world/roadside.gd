class_name Roadside
extends Node3D
## What stands beside the coast road (D218): small sights, and the road's own lamps, which are out until the big lantern
## of their stretch burns again. Everything is built by tools/coast/roadside_bake.gd out of Astra's kit.

const SCENE := preload("res://region1/roadside.scn")
const PIECES := preload("res://region1/roadside_pieces.res")
## Which lantern brings back the lamps of the road up to so many metres.
const STRETCHES := [[140.0, "L1"], [232.0, "L2"], [272.0, "T1"], [300.0, "T2"], [336.0, "T3"], [INF, "L3"]]
## Stone lamps that were on the island already, beside the stairs, among the stones and on the quay: place, metres along the road.
const OLD_LAMPS := [[Vector3(86, 4.56, -116), 142.0], [Vector3(98, 4.711, -116), 152.0], [Vector3(87, 8.485, -126), 163.0], [Vector3(97, 8.597, -126), 163.0], [Vector3(87, 11.696, -136), 173.0],
		[Vector3(97, 11.669, -136), 173.0], [Vector3(150, 12.5, -160), 243.0], [Vector3(176, 12.645, -164), 269.0], [Vector3(189, 12.5, -146), 282.0], [Vector3(207, 12.506, -178), 298.0],
		[Vector3(212, 12.331, -163), 304.0], [Vector3(218, 12.5, -172), 306.0], [Vector3(214, 12.5, -152), 308.0], [Vector3(225, 12.514, -177), 311.0], [Vector3(239, 1.54, -84), 399.0],
		[Vector3(245, 1.54, -83), 399.0], [Vector3(253, 1.54, -83), 401.0], [Vector3(266, 1.54, -84), 403.0], [Vector3(267, 1.54, -96), 403.0], [Vector3(274, 1.54, -92), 403.0]]
## What Astra had already set where the road passes. With the sights here, the camps, the people, the lanterns and the
## places to gather, no stretch of the road is longer than 20 m without one (tools/story_check.gd, part sights).
const LANDMARKS := {"the wreck": Vector3(36, 0.9, -22), "a harbour light": Vector3(72, 1.5, -28), "washing on a line": Vector3(85, 1.5, -27), "Yuzu's line": Vector3(77.3, 1.5, -42.4),
		"a tent by the road": Vector3(52, 2.9, -76), "a banner": Vector3(74, 4.5, -115), "two lamps on the landing": Vector3(87, 8.5, -126), "the altar": Vector3(92, 12.5, -150),
		"a carved stone": Vector3(171, 12.5, -153), "a fallen lintel": Vector3(184, 12.5, -165), "the ring of stones": Vector3(201, 12.5, -152), "crates on the quay": Vector3(242, 1.53, -94), "the sea-gate": Vector3(255, 1.53, -94)}
const NEXT := 0.14  ## s from one lamp to the next, when a stretch comes back
const CATCH := 0.5  ## s one takes to burn up
const FLAME := 1.47  ## m, of a stone lamp of full size
const TRAIL_SIZE := 0.8  ## of the trail lanterns, against the big three

var lamps: Array[Dictionary] = []  ## at, turn, metres, by (the lantern's id), size, big (it is the lantern itself), lit (0 to 1), after (s)
var _made: Node3D
var _drawn: Array = []  ## [MultiMesh, its lamps]


func _init() -> void:
	name = "Roadside"


## `coast` is the island: its trees' and houses' paint is the sights' too.
func build(coast: Node3D) -> void:
	var paint: ShaderMaterial
	for m: Node in coast.get_node("Island").get_children():
		if m is MeshInstance3D and m.name.begins_with("A_"):
			paint = (m as MeshInstance3D).mesh.surface_get_material(0)
			break
	_made = SCENE.instantiate()
	add_child(_made)
	StoryProps.paint = _for_loose_things(paint, coast)
	for m: MeshInstance3D in _made.get_children():
		m.material_override = paint
		for l: Array in m.get_meta(&"lamps", []):
			_lamp(l[0], l[1], l[2], 0.62)
	for l: Array in OLD_LAMPS:
		_lamp(l[0], 0.0, l[1], 1.0)
	var stone := lamps.duplicate()
	for id: String in StoryWorld.LANTERNS:
		lamps.append({"at": StoryWorld.LANTERNS[id].at, "turn": 0.0, "metres": 0.0, "by": id, "size": 1.0, "big": true, "lit": 0.0, "after": -1.0})
	for id: String in StoryWorld.TRAIL:
		lamps.append({"at": StoryWorld.TRAIL[id][1], "turn": 0.0, "metres": 0.0, "by": id, "size": TRAIL_SIZE, "big": true, "lit": 0.0, "after": -1.0})
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.4
	var paper := preload("res://region1/road_paper.gdshader")
	_draw_all(stone, piece("stone_paper"), paper, coast, 0.0)
	_draw_all(lamps.filter(func(l: Dictionary) -> bool: return l.big), piece("lantern_paper"), paper, coast, 0.0)
	_draw_all(stone, quad, preload("res://region1/road_lamp.gdshader"), coast, FLAME)
	set_process(false)


## The island's paint takes a point's place in its mesh for its place on the map, true only of what was built where it
## stands. What the quests put down or move needs one that asks where the thing itself is.
func _for_loose_things(paint: ShaderMaterial, coast: Node3D) -> ShaderMaterial:
	const PLACE := "pos=VERTEX;"
	const FACING := "norm=normalize(NORMAL);"
	var code := paint.shader.code
	if not (code.contains(PLACE) and code.contains(FACING)):
		push_error("[Roadside] the island's shader has changed: the quests' boats and lanterns take its haze wrongly")
		return paint
	var out: ShaderMaterial = paint.duplicate()
	out.shader = Shader.new()
	out.shader.code = code.replace(PLACE, "pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;").replace(FACING, "norm=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);")
	coast.surfaces.append(out)
	return out


static func piece(id: String) -> Mesh:
	return PIECES.get_item_mesh(PIECES.find_item_by_name(id))


func _lamp(at: Vector3, turn: float, metres: float, size: float) -> void:
	for s: Array in STRETCHES:
		if metres < s[0]:
			lamps.append({"at": at, "turn": turn, "metres": metres, "by": s[1], "size": size, "big": false, "lit": 0.0, "after": -1.0})
			return


## Everything there is to see along the way, by name, and where it stands.
func sights() -> Dictionary:
	var out := LANDMARKS.duplicate()
	for m: Node in _made.get_children():
		if m.has_meta(&"at"):
			out["roadside " + m.name] = m.get_meta(&"at")
	for group: String in ["r1_camp", "r1_npc", "r1_lantern", "r1_gather", "r1_statue"]:
		for n: Node3D in get_tree().get_nodes_in_group(group):
			out["%s %s" % [group, n.get_path()]] = n.global_position
	return out


## `mesh` at each of these lamps, in one draw; its shader knows how far each lamp has caught.
func _draw_all(which: Array, mesh: Mesh, shader: Shader, coast: Node3D, up: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	coast.surfaces.append(mat)  # the haze and the opening before the hero are the island's
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_custom_data = true
	all.mesh = mesh
	all.instance_count = which.size()
	for i in which.size():
		var l: Dictionary = which[i]
		all.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l.turn).scaled(Vector3.ONE * float(l.size)), l.at + Vector3.UP * up * float(l.size)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_drawn.append([all, which])


## The lamps of every stretch whose lantern burns. `at_once`: as the map opens; else the lantern itself catches first and
## they follow one after the other, outward from it.
func refresh(flags: Dictionary, lanterns: Dictionary, at_once: bool) -> void:
	for id: String in lanterns:
		if not flags.has("lit_" + id):
			for l in lamps:
				if l.by == id and l.lit > 0.0:
					l.lit = 0.0
					l.after = -1.0
			continue
		var out := lamps.filter(func(l: Dictionary) -> bool: return l.by == id and l.lit == 0.0 and l.after < 0.0)
		var from: Vector3 = lanterns[id]
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.at) < from.distance_squared_to(b.at))
		for i in out.size():
			out[i].after = 0.0 if at_once or out[i].big else 0.4 + NEXT * i
			if at_once:
				out[i].lit = 1.0
	_show()
	set_process(lamps.any(func(l: Dictionary) -> bool: return l.after >= 0.0 and l.lit < 1.0))


func _process(delta: float) -> void:
	var busy := false
	for l in lamps:
		if l.after < 0.0 or l.lit >= 1.0:
			continue
		if l.after > 0.0:
			l.after = maxf(l.after - delta, 0.0)
		else:
			l.lit = minf(l.lit + delta / CATCH, 1.0)
		busy = true
	_show()
	if not busy:
		set_process(false)


func _show() -> void:
	for d: Array in _drawn:
		for i in (d[1] as Array).size():
			(d[0] as MultiMesh).set_instance_custom_data(i, Color(d[1][i].lit, 0, 0, 0))
