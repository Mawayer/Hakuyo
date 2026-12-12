extends DirectionalLight3D
## Warm key light. `light_from` is the world direction TOWARD the light.
## With the camera yawed 45 degrees, world -X is the upper-left of the screen.

@export var light_from := Vector3(-1.0, 1.3, -0.35)


func _ready() -> void:
	var z := light_from.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	basis = Basis(x, y, z)
