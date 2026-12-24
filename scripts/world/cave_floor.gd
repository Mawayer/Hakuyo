class_name CaveFloor
extends "res://scripts/core/arena.gd"
## The floor of Tide Cave, in the arena's place: its rooms and the bridges between them, all at height 0 like the
## arena's. What can be walked on is a list of rectangles that grows as rooms fall; every actor is held inside it.
## The Sea-Gate is the arena's own square round the middle, where the Warden's fight counts its places from.

const SEAM := 1.2  ## a bridge reaches this far into the rooms at its ends, so a walker passes from one to the other

var floors: Array[Rect2] = []


func _init() -> void:
	is_combat_arena = false


func _ready() -> void:
	floor_mesh.visible = false  # the cave has its own


func rebuild() -> void:
	pass


## The nearest place to `p` a body this wide can stand.
func clamp_to_floor(p: Vector3, radius: float) -> Vector3:
	var best := p
	var nearest := INF
	for r in floors:
		var at := Vector3(clampf(p.x, r.position.x + radius, r.end.x - radius), p.y, clampf(p.z, r.position.y + radius, r.end.y - radius))
		var d := at.distance_squared_to(p)
		if d < nearest:
			nearest = d
			best = at
			if d == 0.0:
				break
	return best


func room_around(p: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array([-INF, -INF, -INF, -INF])
	for r in floors:
		if r.has_point(Vector2(p.x, p.z)):
			for i in 4:
				out[i] = maxf(out[i], [p.x - r.position.x, r.end.x - p.x, p.z - r.position.y, r.end.y - p.z][i])
	return out if out[0] > -INF else PackedFloat32Array([0, 0, 0, 0])


## A bridge as the floor list wants it.
static func bridge(r: Rect2) -> Rect2:
	return r.grow_individual(0.0, SEAM, 0.0, SEAM)
