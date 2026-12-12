extends Node3D
## Fixed orthographic isometric camera rig.
## The rig sits on the ground at its look target; the Camera3D child is placed
## camera_distance back along the view direction. All values come from tuning.tres.
## Follows `target` with smoothing, but never drifts more than
## camera_follow_max_offset from the arena centre, so the whole floor stays in view.

@export var target_path: NodePath

@onready var camera: Camera3D = $Camera3D
var target: Node3D

## Screen shake: trauma 0..1, offset = shake_max_offset * trauma^2 * noise. Decays in real time.
var trauma := 0.0
var _noise := FastNoiseLite.new()
var _noise_t := 0.0
var _last_us := 0
## Zoom punch: briefly narrows the ortho view (fraction), recovers in real time.
var _punch := 0.0


func _ready() -> void:
	# Moved in _process on real time (follow, shake, zoom punch) and follows the
	# hero's interpolated transform, so the rig itself is not physics-interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.frequency = 0.08
	_noise.fractal_octaves = 1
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


func zoom_punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func add_trauma(amount: float) -> void:
	trauma = clampf(maxf(trauma, amount), 0.0, 1.0)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	_update_shake(real_dt)
	_punch = move_toward(_punch, 0.0, real_dt * 0.25)
	camera.size = Game.tuning.camera_ortho_size * (1.0 - _punch)
	if target == null:
		return
	var k := 1.0 - exp(-Game.tuning.camera_follow_smoothing * delta)
	global_position = global_position.lerp(_goal(), k)


func _update_shake(real_dt: float) -> void:
	if trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	var t := Game.tuning
	_noise_t += real_dt * 60.0
	var amt := t.shake_max_offset * trauma * trauma
	camera.h_offset = amt * _noise.get_noise_2d(_noise_t, 0.0)
	camera.v_offset = amt * _noise.get_noise_2d(0.0, _noise_t + 100.0)
	trauma = maxf(trauma - t.shake_decay * real_dt, 0.0)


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
