extends Node3D
## Fixed orthographic isometric camera rig.
## The rig sits on the ground at its look target; the Camera3D child is placed
## camera_distance back along the view direction. All values come from tuning.tres.
## Follows `target` with smoothing, but never drifts more than
## camera_follow_max_offset from the arena centre, so the whole floor stays in view.

@export var target_path: NodePath

@onready var camera: Camera3D = $Camera3D
var target: Node3D


func _ready() -> void:
	if not target_path.is_empty():
		target = get_node_or_null(target_path) as Node3D
	apply_settings()
	Game.tuning_reloaded.connect(apply_settings)
	if target:
		global_position = _goal()
	reset_physics_interpolation()


func apply_settings() -> void:
	var t := Game.tuning
	var b := Basis.from_euler(Vector3(deg_to_rad(t.camera_pitch_deg), deg_to_rad(t.camera_yaw_deg), 0.0))
	camera.transform = Transform3D(b, b.z * t.camera_distance)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = t.camera_ortho_size
	camera.near = 0.1
	camera.far = t.camera_distance + 200.0


func _process(delta: float) -> void:
	if target == null:
		return
	var k := 1.0 - exp(-Game.tuning.camera_follow_smoothing * delta)
	global_position = global_position.lerp(_goal(), k)


func _goal() -> Vector3:
	var p := target.get_global_transform_interpolated().origin
	var flat := Vector2(p.x, p.z).limit_length(Game.tuning.camera_follow_max_offset)
	return Vector3(flat.x, 0.0, flat.y)


## Screen-space right / up directions projected onto the ground plane.
func ground_right() -> Vector3:
	var x := camera.global_basis.x
	return Vector3(x.x, 0.0, x.z).normalized()


func ground_up() -> Vector3:
	var z := camera.global_basis.z
	return Vector3(-z.x, 0.0, -z.z).normalized()


## World point on the plane Y = height under a screen (viewport) position.
func screen_to_ground(screen_pos: Vector2, height := 0.0) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector3(origin.x, height, origin.z)
	var t := (height - origin.y) / dir.y
	return origin + dir * t
