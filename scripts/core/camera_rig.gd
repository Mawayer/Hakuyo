extends Node3D
## Fixed orthographic isometric camera rig.
## The rig node sits on the ground at the look target; the Camera3D child is placed
## `distance` metres back along the view direction. Values move to tuning.tres in step 2.

@export var pitch_deg := -30.0
@export var yaw_deg := 45.0
@export var distance := 30.0
@export var ortho_size := 9.5

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	apply_settings()


func apply_settings() -> void:
	var basis := Basis.from_euler(Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0.0))
	camera.transform = Transform3D(basis, basis.z * distance)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = ortho_size
	camera.near = 0.1
	camera.far = 200.0
