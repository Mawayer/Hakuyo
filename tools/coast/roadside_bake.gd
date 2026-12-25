extends SceneTree
## Builds region1/roadside.scn: what stands beside the coast road (D218), one mesh per sight, out of the kit pieces that
## island/build.py puts into kit.bin. Every piece is set down on the island's own ground.
##
##     .\tools\godot.ps1 --headless -s tools/coast/roadside_bake.gd
##
## The meshes have no material: scripts/world/roadside.gd gives them the island's, so they cost its shader nothing new and
## open in front of the hero as its trees do.

const HERE := "res://tools/coast/"
const OUT := "res://region1/roadside.scn"
const OUT_SINGLE := "res://region1/roadside_pieces.res"

## id: metres along the road, metres to its right (minus: left), then the pieces. A piece: name, metres along the road,
## metres toward it, turn in degrees (0 faces the road), size, and, if it doesn't lie flat on the ground, its height and tilt.
const SIGHTS := {
	# the beach: the boats the bell brought came in whole, and empty
	"boat": [14.0, 5.6, [["FishingSkiff", 0.0, 0.0, 12.0, 0.92, 0.0, 5.0], ["MooringCoil", -2.2, 1.3, 0.0, 1.0], ["Driftwood", 2.9, 1.2, 60.0, 1.0], ["Shingle", 3.4, -0.6, 20.0, 0.7]]],
	# a stone gate no higher than he is, with what people leave at one
	"wayside": [62.0, 4.6, [["LintelRuin", 0.0, -0.3, 0.0, 0.62], ["CatchTray", 0.0, 0.75, 8.0, 0.7], ["PearlDaisies", -0.9, 0.5, 0.0, 1.1], ["SunPoppies", 1.0, 0.35, 40.0, 1.0], ["Reef", -1.6, -0.5, 30.0, 0.4]]],
	# what two women on their way to a boat could not carry any farther
	"dropped": [97.0, -3.9, [["TeaCrate", 0.0, 0.0, 24.0, 0.9, 0.12, 27.0], ["TeaCrate", -1.3, -0.5, -12.0, 0.9], ["SakeCask", 1.2, 0.35, 0.0, 0.85, 0.3, 90.0], ["CatchTray", 0.5, 0.95, 40.0, 0.7], ["ReedTuft", 0.6, -0.6, 0.0, 1.2], ["DuneGrass", -1.9, 0.2, 10.0, 1.0]]],
	"stones": [131.0, 4.4, [["Reef", 0.0, 0.0, 0.0, 0.62], ["Reef", 0.12, 0.0, 70.0, 0.42, 0.55], ["Reef", 0.05, 0.05, 150.0, 0.27, 0.93], ["Shingle", 1.3, 0.2, 200.0, 0.7], ["PearlDaisies", -1.0, 0.5, 90.0, 1.0]]],
	# the foot of the shrine's stairs
	"steps": [145.5, 4.8, [["MoonStone", 0.0, -0.4, 10.0, 0.5], ["CatchTray", 0.1, 0.8, -10.0, 0.75], ["PearlDaisies", 1.1, 0.3, 20.0, 1.2], ["SunPoppies", -1.1, 0.4, 0.0, 1.1], ["Shingle", -1.7, -0.6, 90.0, 0.7]]],
	# a rest in the woods: two logs, a crate for a table, and a fire long out
	"rest": [204.0, 5.0, [["Driftwood", -1.2, 0.0, 78.0, 1.5], ["Driftwood", 0.1, -1.1, 4.0, 1.6], ["TeaCrate", 0.15, 0.05, 15.0, 0.62], ["SakeCask", 1.5, -0.7, 0.0, 0.8], ["ReedTuft", 1.9, 0.5, 0.0, 1.2], ["SunPoppies", -2.0, -0.8, 0.0, 1.1]]],
	# nine toy boats side by side, all pointing at the Sea-Gate, and flowers where a tenth would lie
	"toys": [240.0, 4.9, [["FishingSkiff", 1.21, -1.20, -49.6, 0.15], ["FishingSkiff", 0.99, -0.88, -46.6, 0.15], ["FishingSkiff", 0.68, -0.65, -43.6, 0.15],
			["FishingSkiff", 0.38, -0.41, -48.1, 0.15], ["FishingSkiff", 0.16, -0.09, -45.1, 0.15], ["FishingSkiff", -0.15, 0.14, -49.6, 0.15],
			["FishingSkiff", -0.45, 0.37, -46.6, 0.15], ["FishingSkiff", -0.67, 0.69, -43.6, 0.15], ["FishingSkiff", -0.97, 0.92, -48.1, 0.15],
			["PearlDaisies", -1.32, 1.25, 0.0, 0.7], ["Shingle", -1.9, 1.0, 0.0, 0.8]]],
	"table": [268.0, -4.6, [["OfferingTable", 0.0, 0.0, 0.0, 0.72], ["SunPoppies", -1.6, 0.3, 0.0, 1.1], ["PearlDaisies", 1.6, 0.4, 50.0, 1.1], ["MoonStone", 0.0, -1.7, 12.0, 0.55]]],
	"lanterns": [306.5, -4.4, [["LanternLine", 0.0, 0.0, 0.0, 0.8], ["SakeCask", 2.7, 0.3, 0.0, 0.8], ["ReedTuft", -2.6, 0.2, 0.0, 1.1]]],
	# a bench over the drop to the terraces
	"lookout": [330.0, 4.8, [["SplitRail", 0.0, -1.5, 0.0, 1.0], ["Driftwood", 0.0, -0.1, 3.0, 1.7], ["SakeCask", -1.9, -0.5, 0.0, 0.8], ["CinderFan", 2.2, -0.4, 40.0, 0.6]]],
	"nets": [341.5, -4.9, [["MendingNet", 0.0, 0.0, 0.0, 0.95], ["CatchTray", 0.9, 0.8, 18.0, 0.8], ["MooringCoil", -1.0, 0.8, 0.0, 1.0], ["CinderFan", 2.4, -0.4, 100.0, 0.6]]],
	# the hill is still warm: a crack beside the stairs
	"vent": [367.0, 6.2, [["CinderFan", 0.0, 0.0, 0.0, 1.1], ["CinderFan", -1.5, 0.5, 130.0, 0.8], ["Reef", 1.7, -0.4, 40.0, 0.5], ["Reef", 0.3, -1.4, 100.0, 0.7]]],
}

## The road's own lamps: metres along it, metres to its right. They are out until the lantern of their stretch burns again.
const LAMPS: Array[Vector2] = [Vector2(20, -3.5), Vector2(56, 3.6), Vector2(66, -3.6), Vector2(90, 3.6), Vector2(108, -3.6), Vector2(134, -3.8), Vector2(198, -3.7), Vector2(213, 3.7),
		Vector2(236, -3.7), Vector2(265, 3.9), Vector2(309, 3.8), Vector2(333, -3.6), Vector2(346, 3.7), Vector2(357, 3.8), Vector2(370, -3.8), Vector2(388, 3.7)]
const LAMP := "StoneLight"
const LAMP_SIZE := 0.62
## What the quests put on the map, instead of plain boxes (scripts/story/story_props.gd): the piece and its size.
const SINGLE := {"boat": ["FishingSkiff", 0.5], "crate": ["TeaCrate", 0.72], "trail_lantern": ["VotiveLantern", 0.8]}

var _kit := {}
var _road: Path3D
var _space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HERE + "kit.json"))
	var file := FileAccess.open(HERE + "kit.bin", FileAccess.READ)
	for id: String in table:
		var t: Dictionary = table[id]
		file.seek(int(t.at))
		_kit[id] = [0, file.get_buffer(int(t.verts) * 36).to_float32_array(), file.get_buffer(int(t.indices) * 4).to_int32_array()]
	var coast: Node3D = load("res://region1/overland_region_1.tscn").instantiate()
	root.add_child(coast)
	for i in 3:
		await physics_frame
	_road = coast.get_node("Island/MainRoad")
	_space = coast.get_world_3d().direct_space_state
	var out := Node3D.new()
	out.name = "Roadside"
	var total := 0
	for id: String in SIGHTS:
		var s: Array = SIGHTS[id]
		var node := _sight(id, s[0], s[1], s[2])
		total += _finish(node, out)
	# the lamps are all one mesh, so one draw however far he sees
	var lamps := MeshInstance3D.new()
	lamps.name = "Lamps"
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spots := []
	var st := SurfaceTool.new()
	for l: Vector2 in LAMPS:
		var one := _sight("lamp", l.x, l.y, [[LAMP, 0.0, 0.0, 0.0, LAMP_SIZE]])
		st.append_from(one.mesh, 0, Transform3D.IDENTITY)
		for wall in one.get_children():
			one.remove_child(wall)
			lamps.add_child(wall)
		spots.append([one.get_meta(&"at"), one.get_meta(&"turn"), l.x])
		one.free()
	lamps.mesh = st.commit()
	lamps.set_meta(&"lamps", spots)
	total += _finish(lamps, out)
	var pack := PackedScene.new()
	var err := pack.pack(out)
	if err == OK:
		err = ResourceSaver.save(pack, OUT, ResourceSaver.FLAG_COMPRESS)
	# single pieces: the story's own things, and the paper of the lanterns
	var single := MeshLibrary.new()
	for id: String in SINGLE:
		_keep(single, id, _piece(SINGLE[id][0], SINGLE[id][1]))
	_keep(single, "stone_paper", _paper(LAMP, 1.0))
	_keep(single, "lantern_paper", _paper("VotiveLantern", 1.0))
	if err == OK:
		err = ResourceSaver.save(single, OUT_SINGLE, ResourceSaver.FLAG_COMPRESS)
	print("[roadside] %d sights, %d lamps, %d triangles: %s" % [SIGHTS.size(), LAMPS.size(), total, error_string(err)])
	quit(err)


func _keep(into: MeshLibrary, id: String, mesh: Mesh) -> void:
	var n := into.get_last_unused_item_id()
	into.create_item(n)
	into.set_item_name(n, id)
	into.set_item_mesh(n, mesh)


## One piece at its own place and size.
func _piece(id: String, size: float) -> ArrayMesh:
	var st := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	_put(st, id, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
	return _mesh(st)


func _mesh(st: Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st[0]
	arrays[Mesh.ARRAY_NORMAL] = st[1]
	arrays[Mesh.ARRAY_TEX_UV] = st[2]
	arrays[Mesh.ARRAY_COLOR] = st[3]
	arrays[Mesh.ARRAY_INDEX] = st[4]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The four sheets of paper of a lantern, a little outside its own: roadside.gd paints them dark or burning.
func _paper(id: String, size: float) -> ArrayMesh:
	var v: PackedFloat32Array = _kit[id][1]
	var ix: PackedInt32Array = _kit[id][2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, ix.size(), 3):
		var uv := Vector2.ZERO
		for j in 3:
			uv += Vector2(fposmod(v[ix[t + j] * 9 + 6], 1.0), v[ix[t + j] * 9 + 7]) / 3.0
		if uv.x < 0.75 or uv.y < 0.75:  # the orange corner of the festival sheet
			continue
		for j in 3:
			var k := ix[t + j] * 9
			var n := Vector3(v[k + 3], v[k + 4], v[k + 5])
			st.set_normal(n)
			st.add_vertex((Vector3(v[k], v[k + 1], v[k + 2]) + n * 0.012) * size)
	return st.commit()


func _finish(node: MeshInstance3D, out: Node3D) -> int:
	out.add_child(node)
	node.owner = out
	for c in node.find_children("*", "", true, false):
		c.owner = out
	return node.mesh.surface_get_array_index_len(0) / 3


## One sight: its pieces in one mesh, on the ground, with a wall around each that is worth walking round.
func _sight(id: String, metres: float, side: float, pieces: Array) -> MeshInstance3D:
	var at := _road.to_global(_road.curve.sample_baked(metres))
	var on := _road.to_global(_road.curve.sample_baked(metres + 0.5)) - _road.to_global(_road.curve.sample_baked(metres - 0.5))
	on.y = 0.0
	on = on.normalized()
	var right := on.cross(Vector3.UP)
	var toward := -right * signf(side)  # from the sight to the road
	var origin := at + right * side
	origin.y = _floor(origin)
	var st := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	var node := MeshInstance3D.new()
	node.name = id
	node.position = Vector3.ZERO
	for p: Array in pieces:
		var spot := origin + toward.cross(Vector3.UP) * -float(p[1]) * signf(side) + toward * float(p[2])
		spot.y = _floor(spot) + (float(p[5]) if p.size() > 5 else 0.0)
		var turn := Basis(Vector3.UP, atan2(toward.x, toward.z) + deg_to_rad(p[3])) * Basis(Vector3.BACK, deg_to_rad(p[6] if p.size() > 6 else 0.0))
		_put(st, p[0], Transform3D(turn.scaled_local(Vector3.ONE * float(p[4])), spot))
		_wall(node, p, Transform3D(turn, spot))
	node.mesh = _mesh(st)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta(&"metres", metres)
	node.set_meta(&"at", origin)
	node.set_meta(&"turn", atan2(toward.x, toward.z))
	return node


func _put(st: Array, piece: String, t: Transform3D) -> void:
	var v: PackedFloat32Array = _kit[piece][1]
	var first: int = st[0].size()
	var turn := t.basis.orthonormalized()
	for k in range(0, v.size(), 9):
		st[0].append(t * Vector3(v[k], v[k + 1], v[k + 2]))
		st[1].append(turn * Vector3(v[k + 3], v[k + 4], v[k + 5]))
		# where the piece's sheet lies on region1/coast/atlas.res, and its light as region1/scenery.gdshader reads it
		var sheet := int(v[k + 6])
		var u := v[k + 6] - sheet
		st[2].append(Vector2(sheet % 2 + u, sheet / 2 + v[k + 7]) * 0.5)
		var tile := Vector3i(sheet, int(u * 4.0), int(v[k + 7] * 4.0))
		var flame := tile == Vector3i(0, 1, 2) or tile == Vector3i(1, 3, 3)
		st[3].append(Color(v[k + 8] / 1.25, 1.0, 0.0, 0.5 if flame else 1.0))
	for i: int in _kit[piece][2]:
		st[4].append(first + i)


## Grass, flowers, toys and what lies flat stop nobody.
func _wall(node: Node3D, p: Array, t: Transform3D) -> void:
	var v: PackedFloat32Array = _kit[p[0]][1]
	var box := AABB(Vector3(v[0], v[1], v[2]), Vector3.ZERO)
	for k in range(0, v.size(), 9):
		box = box.expand(Vector3(v[k], v[k + 1], v[k + 2]))
	box = Transform3D(Basis.from_scale(Vector3.ONE * float(p[4])), Vector3.ZERO) * box
	if p[0] in ["PearlDaisies", "SunPoppies", "ReedTuft", "DuneGrass", "MooringCoil", "Shingle", "CinderFan"] or box.size.y < 0.4 or p.size() > 5 and p[5] > 0.5:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(box.size.x, maxf(box.size.y, 1.0), box.size.z) * Vector3(0.9, 1.0, 0.9)
	body.add_child(shape)
	body.transform = t.translated_local(box.get_center())
	node.add_child(body)


func _floor(p: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 8.0, 1)
	var hit := _space.intersect_ray(ray)
	assert(not hit.is_empty(), "no ground under %s" % p)
	return float(hit.position.y) if hit else p.y
