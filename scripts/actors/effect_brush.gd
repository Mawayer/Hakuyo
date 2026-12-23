class_name EffectBrush
extends MeshInstance3D
## Draws strokes in world space, all in one mesh and one draw call (after Astra pack 20's brush).
## begin(), then strokes, then upload(). cam_x, cam_y and cam_z are the live camera's axes, so flat shapes
## face it in both cameras.

## Unit directions around the floor, one per bound of SpecialArcs' wall clipping.
const N := 128
static var DIRS := _directions()

var surface := ArrayMesh.new()
var paint := ShaderMaterial.new()
var cam_x := Vector3.RIGHT
var cam_y := Vector3.UP
var cam_z := Vector3.BACK

## The triangles of the mesh being built, uploaded in one call: a call into the engine for each vertex
## took most of the build. The buffers only grow; the first _n entries are this build's.
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _n := 0
var _set_uvs := PackedInt32Array()  # where the last build wrote UVs: every other vertex has none


static func _directions() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in N:
		out.append(Vector3(-sin(TAU * i / N), 0.0, -cos(TAU * i / N)))
	return out


func _init() -> void:
	mesh = surface
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func begin() -> void:
	for i in _set_uvs:
		_uvs[i] = Vector2.ZERO
	_set_uvs.clear()
	_n = 0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var b := cam.global_basis
		cam_x = b.x
		cam_y = b.y
		cam_z = b.z


func upload() -> void:
	surface.clear_surfaces()
	if _n == 0: return  # an empty surface is an engine error
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points.slice(0, _n)
	arrays[Mesh.ARRAY_COLOR] = _colors.slice(0, _n)
	arrays[Mesh.ARRAY_TEX_UV] = _uvs.slice(0, _n)
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func triangles() -> int:
	return _n / 3


func _room(more: int) -> void:
	if _n + more <= _points.size(): return
	var size := maxi(6144, _points.size() * 2)
	_points.resize(size)
	_colors.resize(size)
	_uvs.resize(size)


func _uv(i: int, uv: Vector2) -> void:
	_uvs[i] = uv
	_set_uvs.append(i)


func tri(a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	_room(3)
	var n := _n
	_points[n] = a
	_points[n + 1] = b
	_points[n + 2] = c
	_colors[n] = ink
	_colors[n + 1] = ink
	_colors[n + 2] = ink
	_n = n + 3


## A quad a-b-c-d: `ink` at a and b, `tail` at c and d.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color, tail: Color) -> void:
	_room(6)
	var n := _n
	_points[n] = a
	_points[n + 1] = b
	_points[n + 2] = c
	_points[n + 3] = a
	_points[n + 4] = c
	_points[n + 5] = d
	_colors[n] = ink
	_colors[n + 1] = ink
	_colors[n + 2] = tail
	_colors[n + 3] = ink
	_colors[n + 4] = tail
	_colors[n + 5] = tail
	_n = n + 6


## A stroke from a to b, `width` wide at a and `end_width` at b, where it has `faint` of its strength left.
func streak(a: Vector3, b: Vector3, width: float, ink: Color, end_width := 0.0, faint := 1.0) -> void:
	var side := (b - a).cross(cam_z).normalized()
	var h := side * width * 0.5
	var k := side * end_width * 0.5
	face(a - h, a + h, b + k, b - k, ink, Color(ink, ink.a * faint))


## A soft round light facing the camera.
func glow(p: Vector3, w: float, h: float, ink: Color) -> void:
	var l := cam_x * w
	var u := cam_y * h
	var n := _n
	face(p - l - u, p - l + u, p + l + u, p + l - u, ink, ink)
	_uv(n, Vector2(1, 1))
	_uv(n + 1, Vector2(1, 3))
	_uv(n + 2, Vector2(3, 3))
	_uv(n + 3, Vector2(1, 1))
	_uv(n + 4, Vector2(3, 3))
	_uv(n + 5, Vector2(3, 1))


## A glint with four rays in a soft light.
func star(p: Vector3, w: float, ink: Color, a: float) -> void:
	if a <= 0.0: return
	glow(p, w * 1.22, w * 0.9, Color(ink, 0.68 * a))
	var front := p + cam_z * 0.002
	for i in 4:
		var ray := (cam_x if i % 2 == 0 else cam_y * 0.67) * (w if i < 2 else -w)
		streak(p, p + ray, ray.length() * 0.21, Color(ink, 0.62 * a))
		streak(front, front + ray * 0.85, ray.length() * 0.088, Color(1.0, 0.98, 0.91, a))


## A flat ring from r to r + width; `reach` (N bounds) cuts it at walls.
func circle(p: Vector3, r: float, width: float, ink: Color, step := 2, reach := PackedFloat32Array()) -> void:
	if ink.a <= 0.005 or r + width <= 0.01: return
	var lo := maxf(r, 0.0)
	var hi := r + width
	var cut := not reach.is_empty()
	for i in range(0, N, step):
		var j := (i + step) % N
		if cut and minf(reach[i], reach[j]) < hi - 0.002: continue
		var x := DIRS[i]
		var y := DIRS[j]
		face(p + x * lo, p + x * hi, p + y * hi, p + y * lo, ink, ink)


## One piece of a blade's wake, from the older blade (hilt a, tip b) to the newer one (d, c): a sheet of
## ink with a bright edge along the tips.
func sheet(a: Vector3, b: Vector3, d: Vector3, c: Vector3, ink: Color, edge: Color, old: float, new: float) -> void:
	face(a, b, c, d, Color(ink, old * 0.6), Color(ink, new * 0.6))
	face(a.lerp(b, 0.8 + 0.18 * (1.0 - old)), b, c, d.lerp(c, 0.8 + 0.18 * (1.0 - new)), Color(edge, old), Color(edge, new))
