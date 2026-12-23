extends "res://scripts/core/camera_rig.gd"

func _goal() -> Vector3:
 return target.get_global_transform_interpolated().origin

