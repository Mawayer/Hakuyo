class_name RarityLeaves
extends MultiMeshInstance3D
## The Hakuyō leaves that drift around rare gear (D152): some circle the body for what he wears, smaller
## ones come off the weapon and the shield for theirs. Blank gear has none. All of them are one draw call;
## the shader moves them and this only keeps the weapon's leaves near the weapon.

const SHADER := preload("res://shaders/rarity_leaves.gdshader")
const KINDS := {
	"verdant": {"count": 3, "outer": Color(0.36, 0.79, 0.46), "speed": 0.26, "scale": 0.88, "opacity": 0.64, "span": 0.68},
	"amber": {"count": 6, "outer": Color(0.94, 0.60, 0.24), "speed": 0.34, "scale": 1.08, "opacity": 0.90, "span": 0.76},
	"crimson": {"count": 7, "outer": Color(0.88, 0.27, 0.32), "speed": 0.38, "scale": 1.12, "opacity": 0.90, "span": 0.80},
	"gilded": {"count": 8, "outer": Color(0.96, 0.78, 0.29), "speed": 0.40, "scale": 1.16, "opacity": 0.94, "span": 0.84},
}
const BODY_FROM := 0.20  ## metres above his feet where the body's leaves start
const FOLLOW := 9.0  ## how quickly a weapon's leaves catch up with it, per second
const MOST := 16

var body := "blank"
var _held: Array = []  # [prop, point in the prop's space], one per leaf after the body's
var _at := PackedVector3Array()


func _init() -> void:
	name = "RarityLeaves"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # the leaves drift every drawn frame
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _leaf()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-1.6, -0.4, -1.6), Vector3(3.2, 2.4, 3.2))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 5
	material_override = mat
	hide()
	set_process(false)


## body_rarity: the best of the clothes that show. held: [rarity, [[prop, point], ...]] per weapon or shield,
## a leaf for every point.
func show_for(body_rarity: String, held: Array) -> void:
	body = body_rarity
	_held.clear()
	var n := 0
	if KINDS.has(body):
		for i in KINDS[body].count:
			_leaf_at(n, KINDS[body], 1.0, 1.0)
			multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(0, BODY_FROM, 0)))
			n += 1
	for h: Array in held:
		if not KINDS.has(h[0]):
			continue
		for point: Array in h[1]:
			if n >= MOST:
				break
			_leaf_at(n, KINDS[h[0]], 0.30, 0.62)
			_held.append(point)
			n += 1
	multimesh.visible_instance_count = n
	visible = n > 0
	set_process(not _held.is_empty())
	_at.clear()
	if is_inside_tree():
		_process(0.0)


func count() -> int:
	return multimesh.visible_instance_count


func held_count() -> int:
	return _held.size()


## Goes with him when the camera or death fades him out: 1 solid, 0 gone.
func fade(to: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("fade_mask", clampf(to, 0.0, 1.0))


func _leaf_at(i: int, kind: Dictionary, wide: float, big: float) -> void:
	multimesh.set_instance_color(i, Color(kind.outer, kind.opacity))
	# speed, size, how wide it circles, how far it rises
	multimesh.set_instance_custom_data(i, Color(kind.speed, kind.scale * big, wide, kind.span * (1.0 if wide == 1.0 else 0.42)))


func _process(delta: float) -> void:
	var into := global_transform.affine_inverse()
	var first := _at.is_empty()
	_at.resize(_held.size())
	var from := multimesh.visible_instance_count - _held.size()
	for i in _held.size():
		var prop: Node3D = _held[i][0]
		if not is_instance_valid(prop) or not prop.is_inside_tree():
			continue
		var to: Vector3 = into * (prop.global_transform * (_held[i][1] as Vector3)) - Vector3(0, 0.10, 0)
		_at[i] = to if first else _at[i].lerp(to, 1.0 - exp(-FOLLOW * delta))
		multimesh.set_instance_transform(from + i, Transform3D(Basis.IDENTITY, _at[i]))


static func _leaf() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, -0.058, 0), Vector3(0.002, -0.022, 0), Vector3(0.004, 0.018, 0), Vector3(-0.006, 0.060, 0),
			Vector3(-0.020, -0.032, 0), Vector3(-0.028, 0.004, 0), Vector3(-0.020, 0.036, 0), Vector3(0.022, -0.028, 0), Vector3(0.030, 0.008, 0), Vector3(0.018, 0.038, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.85, 0), Vector2(1, 0.34), Vector2(1, 0.68), Vector2(0.95, 1), Vector2(0.04, 0.22),
			Vector2(0.02, 0.52), Vector2(0.05, 0.80), Vector2(0.04, 0.26), Vector2(0.02, 0.56), Vector2(0.05, 0.82)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 4, 1, 1, 4, 5, 1, 5, 2, 2, 5, 6, 2, 6, 3, 0, 1, 7, 1, 8, 7, 1, 2, 8, 2, 9, 8, 2, 3, 9])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
