extends DirectionalLight3D
## Warm key light. `light_from` is the world direction TOWARD the light.
## With the camera yawed 45 degrees: world -X is the upper-left of the screen and
## +X+Z points toward the viewer. The default comes from the upper-left of the
## screen, tilted slightly toward the viewer so faces turned to the camera stay lit.
## Also drives the toon shader's global sun_direction so both always agree.

@export var light_from := Vector3(-0.55, 1.3, 0.7)


func _ready() -> void:
	add_to_group("sun")
	apply()


func apply() -> void:
	var z := light_from.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	basis = Basis(x, y, z)
	RenderingServer.global_shader_parameter_set("sun_direction", z)
	RenderingServer.global_shader_parameter_set("sun_color", light_color)
