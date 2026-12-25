class_name World
extends Node3D
## The island: everything tools/bake_world.py made, set down and drawn, and the one place that answers
## "what is under these feet" and "what is in the way". There are no physics bodies in this game: the ground is a
## table of heights and the rest are circles, boxes, discs and bridges, so a slope or a stair never slows anyone.

const VOID_Y := -13.0  ## below this you are in the cloud, and the wind throws you back
const HASH := 10.0

var half := 180.0
var cell := 1.5
var n := 241
var h := PackedFloat32Array()
var data := {}
var camps := {}
var isles: Array = []       ## [x, z, y, r]
var bridges: Array = []
var pools: Array = []
var rounds: Array = []      ## [x, z, r, bottom, top]
var boxes: Array = []       ## [x, z, hx, hz, turn, bottom, top, ridge, sin, cos]
var updrafts: Array = []    ## [Vector3 foot, radius, top y]
var _near := {}
var meshes := {}
var mats := {}
var tex := {}
var height_tex: ImageTexture
var sky_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var grass: MultiMeshInstance3D
var storm := 0.0
var _dome: MeshInstance3D
var _clouds: MeshInstance3D


func _init() -> void:
	name = "World"


func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	h = FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	n = int(data.n)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, h.to_byte_array())
	height_tex = ImageTexture.create_from_image(img)
	for t: String in ["ground", "light", "mask", "atlas", "leaves", "noise", "map"]:
		tex[t] = load("res://tex/%s.png" % t)
	camps = data.camps
	pools = data.pools
	for a: Array in data.isles:
		isles.append([float(a[0]), float(a[1]), float(a[2]), float(a[3])])
	for b: Dictionary in data.bridges:
		var p := Vector3(b.a[0], b.a[1], b.a[2])
		var q := Vector3(b.b[0], b.b[1], b.b[2])
		var flat := Vector2(q.x - p.x, q.z - p.z)
		bridges.append({"a": p, "b": q, "half": float(b.half), "rise": float(b.rise), "len": flat.length(), "dir": flat.normalized(), "piece": b.piece})
	_make_mats()
	_read_pieces()
	_ground()
	_set_down()
	_bridges()
	_pools()
	_falls()
	_grass()
	_sky()
	for r: Array in data.round:
		_file(rounds, r, float(r[2]))
	for b: Array in data.box:
		b.append(sin(float(b[4])))
		b.append(cos(float(b[4])))
		_file(boxes, b, maxf(float(b[2]), float(b[3])) * 1.42)
	updrafts = [[Vector3(0, 12, 34), 2.4, 40.0], [Vector3(-9.5, 12, -9.5), 2.6, 62.0], [Vector3(24, 4, 78), 2.4, 30.0], [Vector3(-24, 4, 80), 2.4, 30.0],
			[Vector3(-70, 8, 24), 2.4, 32.0], [Vector3(70, 10, 12), 2.4, 38.0], [Vector3(116, 10, -26), 2.4, 40.0], [Vector3(0, 4, 118), 2.6, 30.0]]
	for u: Array in updrafts:
		u[0].y = ground(u[0].x, u[0].z)


func _file(into: Array, what: Array, r: float) -> void:
	var idx := into.size()
	into.append(what)
	var tag := 0 if into == rounds else 1
	for i in range(floori((what[0] - r - 1.0) / HASH), floori((what[0] + r + 1.0) / HASH) + 1):
		for j in range(floori((what[1] - r - 1.0) / HASH), floori((what[1] + r + 1.0) / HASH) + 1):
			var key := i * 4096 + j
			if not _near.has(key):
				_near[key] = [[], []]
			_near[key][tag].append(idx)


# ---------------------------------------------------------------- what is where
func ground(x: float, z: float) -> float:
	var u := clampf((x + half) / cell, 0.0, n - 1.001)
	var v := clampf((z + half) / cell, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * n + i
	return (h[k] * (1.0 - u) + h[k + 1] * u) * (1.0 - v) + (h[k + n] * (1.0 - u) + h[k + n + 1] * u) * v


func normal(x: float, z: float) -> Vector3:
	return Vector3(ground(x - 0.6, z) - ground(x + 0.6, z), 1.2, ground(x, z - 0.6) - ground(x, z + 0.6)).normalized()


## The highest thing to stand on at (x, z) that is no more than `step` above `y`. The second value says what it is:
## 0 ground, 1 an isle, a bridge, a roof.
func floor_at(x: float, y: float, z: float, step := 0.6) -> Vector2:
	var best := ground(x, z)
	var kind := 0.0
	for a: Array in isles:
		var dx: float = x - a[0]
		var dz: float = z - a[1]
		if a[2] <= y + step and a[2] > best and dx * dx + dz * dz < a[3] * a[3]:
			best = a[2]
			kind = 1.0
	for b: Dictionary in bridges:
		var s := _on_bridge(b, x, z)
		if s.x >= 0.0 and s.x <= 1.0 and absf(s.y) <= b.half:
			var by: float = lerpf(b.a.y, b.b.y, s.x) + b.rise * sin(PI * s.x)
			if by <= y + step + 0.3 and by > best:
				best = by
				kind = 1.0
	var cellmates: Variant = _near.get(floori(x / HASH) * 4096 + floori(z / HASH))
	if cellmates != null:
		for k: int in cellmates[1]:
			var b: Array = boxes[k]
			var dx: float = x - b[0]
			var dz: float = z - b[1]
			var lx: float = dx * b[9] - dz * b[8]
			var lz: float = dx * b[8] + dz * b[9]
			var over: float = 0.75 if b[7] > 0.0 else 0.0
			if absf(lx) < b[2] + over and absf(lz) < b[3] + over:
				var top: float = b[6] + b[7] * (1.0 - minf(absf(lz) / (b[3] + over), 1.0))
				if top <= y + step and top > best:
					best = top
					kind = 1.0
		for k: int in cellmates[0]:
			var r: Array = rounds[k]
			if r[2] < 0.5 or r[4] > y + step or r[4] <= best:
				continue
			var dx: float = x - r[0]
			var dz: float = z - r[1]
			if dx * dx + dz * dz < r[2] * r[2]:
				best = r[4]
				kind = 1.0
	return Vector2(best, kind)


func _on_bridge(b: Dictionary, x: float, z: float) -> Vector2:
	var dx: float = x - b.a.x
	var dz: float = z - b.a.z
	return Vector2((dx * b.dir.x + dz * b.dir.y) / b.len, dz * b.dir.x - dx * b.dir.y)


## Out of every trunk, wall and post. Feet at p.y, `r` thick, 1.5 tall.
func push_out(p: Vector3, r: float) -> Vector3:
	var cellmates: Variant = _near.get(floori(p.x / HASH) * 4096 + floori(p.z / HASH))
	if cellmates == null:
		return p
	for k: int in cellmates[0]:
		var c: Array = rounds[k]
		if p.y > c[4] - 0.3 or p.y + 1.4 < c[3]:
			continue
		var dx: float = p.x - c[0]
		var dz: float = p.z - c[1]
		var want: float = c[2] + r
		var d2 := dx * dx + dz * dz
		if d2 < want * want:
			var d := sqrt(d2)
			if d < 0.001:
				p.x += want
			else:
				p.x += dx / d * (want - d)
				p.z += dz / d * (want - d)
	for k: int in cellmates[1]:
		var b: Array = boxes[k]
		if p.y > b[6] - 0.4 or p.y + 1.4 < b[5]:
			continue
		var dx: float = p.x - b[0]
		var dz: float = p.z - b[1]
		var lx: float = dx * b[9] - dz * b[8]
		var lz: float = dx * b[8] + dz * b[9]
		var ox: float = b[2] + r - absf(lx)
		var oz: float = b[3] + r - absf(lz)
		if ox > 0.0 and oz > 0.0:
			if ox < oz:
				lx += ox * signf(lx)
			else:
				lz += oz * signf(lz)
			p.x = b[0] + lx * b[9] + lz * b[8]
			p.z = b[1] - lx * b[8] + lz * b[9]
	return p


## One step over the ground from `p` by `move` (flat). Never slower uphill; only a real cliff stops it, and then it slides.
func walk(p: Vector3, move: Vector3, r: float, in_air := false) -> Vector3:
	var to := p + move
	if absf(to.x) > half - 4.0 or absf(to.z) > half - 4.0:
		return p
	var l := Vector2(move.x, move.z).length()
	if l > 0.0001:
		var up := ground(to.x, to.z)
		var climb := up - (p.y if in_air else maxf(p.y, ground(p.x, p.z)))
		if climb > (0.45 if in_air else 0.12 + l * 1.55):
			var nn := normal(to.x, to.z)
			var wall := Vector3(nn.x, 0, nn.z).normalized()
			move -= wall * minf(move.dot(wall), 0.0)
			to = p + move
			up = ground(to.x, to.z)
			climb = up - (p.y if in_air else maxf(p.y, ground(p.x, p.z)))
			if climb > (0.45 if in_air else 0.2 + l * 1.9):
				to = p
	to = push_out(to, r)
	if not in_air:  # the rails of a bridge
		for b: Dictionary in bridges:
			var s := _on_bridge(b, to.x, to.z)
			if s.x > 0.02 and s.x < 0.98 and absf(s.y) > b.half - 0.3 and absf(s.y) < b.half + 0.4 and p.y > ground(p.x, p.z) + 1.0:
				var put: float = (b.half - 0.3) * signf(s.y) - s.y
				to.x -= b.dir.y * put
				to.z += b.dir.x * put
	return to


## How far the eye may stand from `from` toward `to` before something solid is between them (0 to 1).
func sight(from: Vector3, to: Vector3) -> float:
	var steps := 10
	for k in range(1, steps + 1):
		var t := float(k) / steps
		var p := from.lerp(to, t)
		if ground(p.x, p.z) > p.y + 2.6:  # a cliff; a mere slope only lifts the eye
			return maxf(t - 1.0 / steps, 0.3)
		var cellmates: Variant = _near.get(floori(p.x / HASH) * 4096 + floori(p.z / HASH))
		if cellmates != null:
			for i: int in cellmates[1]:
				var b: Array = boxes[i]
				if p.y < b[6] + b[7] * 0.6:
					var dx: float = p.x - b[0]
					var dz: float = p.z - b[1]
					if absf(dx * b[9] - dz * b[8]) < b[2] + 0.4 and absf(dx * b[8] + dz * b[9]) < b[3] + 0.4:
						return maxf(t - 1.0 / steps, 0.3)
	return 1.0


func over_void(x: float, z: float) -> bool:
	return ground(x, z) < -8.0


func pool_at(p: Vector3) -> bool:
	for q: Array in pools:
		if absf(p.y - q[3]) < 1.2 and Vector2(p.x - q[0], p.z - q[1]).length() < q[2] - 0.5:
			return true
	return false


# ---------------------------------------------------------------- drawing it
func _mat(id: String, shader: String, textures := {}, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in textures:
		m.set_shader_parameter(k, textures[k])
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	mats[id] = m
	return m


func _make_mats() -> void:
	_mat("ground", "ground", {"ground": tex.ground, "light": tex.light, "noise": tex.noise})
	_mat("kit", "kit", {"atlas": tex.atlas, "light": tex.light})
	_mat("lid", "lid", {"noise": tex.noise})
	_mat("Sakura", "leaf", {"leaves": tex.leaves}, {"deep": Color("cf5f8f"), "full": Color("ffa3c6"), "other": Color("ffd9e6")})
	_mat("Great", "leaf", {"leaves": tex.leaves}, {"deep": Color("d0689c"), "full": Color("ffaed0"), "other": Color("ffe6ee"), "sway": 2.6})
	_mat("Maple", "leaf", {"leaves": tex.leaves}, {"deep": Color("8a1f2e"), "full": Color("f2502a"), "other": Color("ffb03c")})
	_mat("Bush", "leaf", {"leaves": tex.leaves}, {"deep": Color("1f5a48"), "full": Color("5fb04e"), "other": Color("b9d860"), "sway": 0.6})
	_mat("Bamboo", "leaf", {"leaves": tex.leaves}, {"deep": Color("2a6a44"), "full": Color("79c455"), "other": Color("cfe676"), "sway": 1.8})
	_mat("pool", "pool", {"noise": tex.noise})
	_mat("fall", "fall", {"noise": tex.noise})


func _read_pieces() -> void:
	var f := FileAccess.open("res://data/pieces.bin", FileAccess.READ)
	for id: String in data.pieces:
		var t: Dictionary = data.pieces[id]
		f.seek(int(t.at))
		var c := int(t.verts)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(c * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(c * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(c * 8).to_vector2_array()
		var tone := f.get_buffer(c * 4).to_float32_array()
		var col := PackedColorArray()
		col.resize(c)
		for i in c:
			col[i] = Color(tone[i] * 0.8, 0, 0)
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(t.indices) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, _mat_for(id, t.kind))
		meshes[id] = m


func _mat_for(id: String, kind: String) -> ShaderMaterial:
	if kind == "leaf":
		for k: String in ["Sakura", "Great", "Maple", "Bush", "Bamboo"]:
			if id.begins_with(k):
				return mats[k]
	return mats.lid if kind == "lid" else mats.kit


func _ground() -> void:
	var step := 30
	for cj in range(0, n - 1, step):
		for ci in range(0, n - 1, step):
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var idx := PackedInt32Array()
			var w := mini(step, n - 1 - ci) + 1
			var d := mini(step, n - 1 - cj) + 1
			var high := -99.0
			for j in d:
				for i in w:
					var a := ci + i
					var b := cj + j
					var y := h[b * n + a]
					high = maxf(high, y)
					verts.append(Vector3(a * cell - half, y, b * cell - half))
					var xl := h[b * n + maxi(a - 1, 0)]
					var xr := h[b * n + mini(a + 1, n - 1)]
					var zl := h[maxi(b - 1, 0) * n + a]
					var zr := h[mini(b + 1, n - 1) * n + a]
					norms.append(Vector3(xl - xr, 2.0 * cell, zl - zr).normalized())
			if high < -20.0:
				continue
			for j in d - 1:
				for i in w - 1:
					var o := j * w + i
					if maxf(maxf(verts[o].y, verts[o + 1].y), maxf(verts[o + w].y, verts[o + w + 1].y)) < -22.0:
						continue
					# split along the flatter diagonal: no saw teeth down the cliffs
					if absf(verts[o].y - verts[o + w + 1].y) < absf(verts[o + 1].y - verts[o + w].y):
						idx.append_array([o, o + 1, o + w + 1, o, o + w + 1, o + w])
					else:
						idx.append_array([o, o + 1, o + w, o + 1, o + w + 1, o + w])
			if idx.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mats.ground)
			_show(m)


func _show(m: Mesh, at := Transform3D.IDENTITY, seen := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if seen > 0.0:
		node.visibility_range_end = seen
	add_child(node)
	return node


static func country(x: float, z: float) -> String:
	if z > 58.0:
		return "south"
	if x < -42.0:
		return "west"
	if x > 42.0:
		return "east"
	return "north" if z < -14.0 else "town"


func _set_down() -> void:
	for id: String in data.place:
		var groups := {}
		for a: Array in data.place[id]:
			var c := country(a[0], a[2])
			if not groups.has(c):
				groups[c] = []
			groups[c].append(a)
		var small := id in ["SunPoppies", "PearlDaisies", "TeaCrate", "SakeCask", "EmberPit", "CampStandard"] or id.begins_with("Bush")
		for c: String in groups:
			var list: Array = groups[c]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.use_colors = true  # without it the renderer multiplies every corner's shade by black
			mm.mesh = meshes[id]
			mm.instance_count = list.size()
			for k in list.size():
				var a: Array = list[k]
				mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, a[3]).scaled(Vector3.ONE * float(a[4])), Vector3(a[0], a[1], a[2])))
				mm.set_instance_color(k, Color.WHITE)
				mm.set_instance_custom_data(k, Color(a[5], 0, 0, 0))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.name = id + "_" + c
			if small:
				node.visibility_range_end = 95.0
			add_child(node)


func _bridges() -> void:
	for b: Dictionary in bridges:
		# the arch is built level along +x: shear it so it lands on both banks
		var fall: float = (b.b.y - b.a.y) / b.len
		var along := Vector3(b.dir.x, fall, b.dir.y)
		var side := Vector3(-b.dir.y, 0, b.dir.x)
		_show(meshes[b.piece], Transform3D(Basis(along, Vector3.UP, side), b.a))


func _pools() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := 0
	for p: Array in pools:
		var sides := 40
		var c := Vector3(p[0], p[3], p[1])
		st.set_color(Color(0, 0, 0))
		st.add_vertex(c)
		for ring in 3:
			var q: float = [0.55, 0.86, 1.03][ring]
			for k in sides:
				var a := TAU * k / sides
				var r: float = p[2] * (1.0 + 0.07 * sin(3.0 * a + p[0]) + 0.05 * sin(5.0 * a + p[1])) * q
				st.set_color(Color([0.25, 0.72, 1.0][ring], 0, 0))
				st.add_vertex(c + Vector3(cos(a) * r, 0, sin(a) * r))
		for k in sides:
			var m := (k + 1) % sides
			for v: int in [0, 1 + k, 1 + m]:
				st.add_index(o + v)
			for ring in 2:
				var a := 1 + ring * sides
				var b := a + sides
				for v: int in [a + k, b + k, b + m, a + k, b + m, a + m]:
					st.add_index(o + v)
		o += 1 + 3 * sides
	var m := st.commit()
	m.surface_set_material(0, mats.pool)
	_show(m)


## Ribbons of water: down between the springs, and over the edge into the cloud.
func _falls() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := 0
	var runs := []
	for a: Array in [[Vector2(-116, -14), Vector2(-1, 0.15), 11.0, 15.0, 5.5], [Vector2(-126, 8), Vector2(-1, 0.3), 7.0, 12.6, 4.0], [Vector2(-101, -27), Vector2(0.1, -1), 8.0, 13.2, 4.5],
			[Vector2(-113, 28), Vector2(-0.6, 1), 7.5, 9.8, 4.0], [Vector2(-93, 26), Vector2(0, 1), 8.0, 8.6, 4.0]]:
		runs.append(a)
	for r: Array in runs:
		var d: Vector2 = r[1].normalized()
		var at: Vector2 = r[0] + d * (r[2] - 0.4)
		var side: Vector2 = Vector2(-d.y, d.x) * float(r[4]) * 0.5
		var y: float = r[3] + 0.06
		var pts: Array[Vector3] = [Vector3(at.x, y, at.y)]
		var out := at
		var speed := 0.0
		for k in 60:
			var next := out + d * 0.75
			var g := ground(next.x, next.y)
			if y - g > 0.5:
				speed += 0.30
				y -= speed
				y = maxf(y, g + 0.12)
				if y == g + 0.12:
					speed *= 0.5
			else:
				y = maxf(g, y - 0.1) + 0.10 if g < y + 0.5 else y
			out = next
			pts.append(Vector3(out.x, y, out.y))
			if y < -16.0:
				break
		var l := 0.0
		for k in pts.size():
			if k > 0:
				l += pts[k].distance_to(pts[k - 1])
			for s: float in [-1.0, 1.0]:
				st.set_uv(Vector2(0.5 + 0.5 * s, l / 6.0 * 0.16))
				st.add_vertex(pts[k] + Vector3(side.x, 0, side.y) * s * (1.0 + 0.012 * l))
			if k > 0:
				var e := o + k * 2
				for v: int in [e - 2, e - 1, e, e - 1, e + 1, e]:
					st.add_index(v)
		o += pts.size() * 2
	var m := st.commit()
	m.surface_set_material(0, mats.fall)
	_show(m)


func _grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf_range(-0.4, 0.4)
		var root := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.03, 0.17)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.042
		var tall := rng.randf_range(0.42, 0.72)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.08, 0.24)
		var mid := root + lean * 0.35 + Vector3(0, tall * 0.55, 0)
		for v: Vector3 in [root - side, root + side, mid - side * 0.75, root + side, mid + side * 0.75, mid - side * 0.75, mid - side * 0.75, mid + side * 0.75, root + lean + Vector3(0, tall, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	st.index()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 9000
	var span := 56.0
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.35)), Vector3(rng.randf() * span, 0, rng.randf() * span)))
	grass_mat = _mat("grass", "grass", {"height": height_tex, "ground": tex.ground, "light": tex.light, "mask": tex.mask}, {"span": span})
	mm.mesh.surface_set_material(0, grass_mat)
	grass = MultiMeshInstance3D.new()
	grass.multimesh = mm
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	add_child(grass)


func _sky() -> void:
	var ball := SphereMesh.new()
	ball.radius = 900.0
	ball.height = 1800.0
	ball.radial_segments = 32
	ball.rings = 16
	sky_mat = _mat("sky", "sky", {"noise": tex.noise})
	sky_mat.render_priority = -100
	ball.material = sky_mat
	_dome = _show(ball)
	_dome.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var sea := PlaneMesh.new()
	sea.size = Vector2(1700, 1700)
	sea.subdivide_width = 100
	sea.subdivide_depth = 100
	cloud_mat = _mat("clouds", "clouds", {"noise": tex.noise})
	sea.material = cloud_mat
	_clouds = _show(sea, Transform3D(Basis.IDENTITY, Vector3(0, -17, 0)))
	_clouds.extra_cull_margin = 40.0
	# lands you will not reach, for the eye to rest on
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 13:
		var a := TAU * k / 13.0 + rng.randf_range(-0.15, 0.15)
		var far := rng.randf_range(330.0, 560.0)
		var s := rng.randf_range(5.0, 13.0)
		var id := "Isle%d" % (k % 12)
		var at := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.7), s)), Vector3(cos(a) * far, rng.randf_range(20.0, 95.0), sin(a) * far))
		_show(meshes[id], at)
		_show(meshes["Lid%d" % (k % 12)], at)
		if k % 3 == 0:
			_show(meshes["ToriiBig"], Transform3D(Basis(Vector3.UP, a + PI / 2).scaled(Vector3.ONE * 2.2), at.origin))
		elif k % 3 == 1:
			_show(meshes["GreatL"], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s * 0.17), at.origin))
			_show(meshes["GreatT"], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s * 0.17), at.origin))


func follow(eye: Vector3, hero: Vector3) -> void:
	grass_mat.set_shader_parameter("eye", eye.lerp(hero, 0.7) if hero.y > -90 else eye)
	grass_mat.set_shader_parameter("hero", hero)
	RenderingServer.global_shader_parameter_set("storm_now", storm)
	RenderingServer.global_shader_parameter_set("hero_at", hero + Vector3(0, 1.0, 0) if G.cam.fixed.is_empty() else Vector3(0, -999, 0))
	sky_mat.set_shader_parameter("storm", storm)
	cloud_mat.set_shader_parameter("storm", storm)
