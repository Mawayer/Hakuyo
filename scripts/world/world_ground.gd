class_name WorldGround
extends Node3D
## The ground of a world map, in the place the combat arena has in its own scene (group "arena").
## The arena's floor is flat at height 0 and every actor is pinned to it; here an actor walks on the
## land's own collision, pressed down onto it, and keeps the height that gives.

const PULL := 2.2  ## m/s down, so a walker keeps to the slope it goes down
const SNAP := 0.46
const STEEPEST := 35.0


func _init() -> void:
	add_to_group("arena")


## Sets a body up to walk on slopes and stairs.
static func fit(body: CharacterBody3D) -> void:
	body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	body.floor_snap_length = SNAP
	body.floor_max_angle = deg_to_rad(STEEPEST)


## The land's own walls hold the actors in.
func clamp_to_floor(p: Vector3, _radius: float) -> Vector3:
	return p


## The height of the ground under `p`, looked for from a little above it. No ground there: p's own height.
func floor_y(p: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.4, p + Vector3.DOWN * 5.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return p.y if hit.is_empty() else float(hit.position.y)


## `p` set on the ground.
func on_floor(p: Vector3) -> Vector3:
	return Vector3(p.x, floor_y(p), p.z)
