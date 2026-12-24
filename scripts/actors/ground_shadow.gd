class_name GroundShadow
extends Node3D
## The soft round shadow under an actor. It only says where, how wide and how dark: all of them are
## drawn together, in one draw call however many actors there are (GroundShadow.Crowd).

const MATERIAL_ORDER := -10  ## under the warnings, rings and trails

@export var width := 1.1
## 0 to 1; a falling monster's shadow fades with it.
var opacity := 1.0

static var _all: Array[GroundShadow] = []
static var _crowd: Crowd


func _enter_tree() -> void:
	_all.append(self)
	if not is_instance_valid(_crowd):
		_crowd = Crowd.new()
		get_tree().root.add_child.call_deferred(_crowd)


func _exit_tree() -> void:
	_all.erase(self)


## How many are being drawn, for the tests.
static func drawn() -> int:
	return _crowd.multimesh.visible_instance_count if is_instance_valid(_crowd) else 0


class Crowd extends MultiMeshInstance3D:
	func _init() -> void:
		name = "GroundShadows"
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100  # after everyone has moved
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # it is given where they are drawn
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)  # never out of view, so never measured
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/blob_shadow.gdshader")
		look.render_priority = GroundShadow.MATERIAL_ORDER
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE
		disc.material = look
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = disc
		multimesh.instance_count = 16
		multimesh.visible_instance_count = 0

	func _process(_delta: float) -> void:
		var n := 0
		for s in GroundShadow._all:
			if s.opacity <= 0.0 or not s.is_visible_in_tree():
				continue
			if n == multimesh.instance_count:
				multimesh.instance_count *= 2  # forgets what was set: this frame's are written again
				_process(0.0)
				return
			var at := s.get_global_transform_interpolated()
			multimesh.set_instance_transform(n, at.scaled_local(Vector3(s.width, 1.0, s.width)))
			multimesh.set_instance_custom_data(n, Color(s.opacity, 0.0, 0.0, 0.0))
			n += 1
		if multimesh.visible_instance_count != n:
			multimesh.visible_instance_count = n
