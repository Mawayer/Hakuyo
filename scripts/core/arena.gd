extends Node3D
## Minimal arena: one square floor slab sized from tuning (arena_half_extent)
## plus four invisible walls as a backup to the hard position clamp.

const WALL_THICKNESS := 1.0
const WALL_HEIGHT := 3.0

## The combat test arena (D81): where the F3 stats panel and the T spawner live (the Crossing trial has the panel too).
@export var is_combat_arena := true

@onready var floor_mesh: MeshInstance3D = $Floor
var _walls: Array[CollisionShape3D] = []


func _ready() -> void:
	if is_combat_arena:
		add_to_group("combat_arena")
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for i in 4:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		body.add_child(cs)
		_walls.append(cs)
	_apply_floor_texture()
	rebuild()
	Game.tuning_reloaded.connect(rebuild)


func rebuild() -> void:
	var h := Game.tuning.arena_half_extent
	var box := floor_mesh.mesh as BoxMesh
	box.size = Vector3(h * 2.0, 0.4, h * 2.0)
	var mat := box.material as ShaderMaterial
	mat.set_shader_parameter("half_extent", h)
	var off := h + WALL_THICKNESS * 0.5
	var specs := [
		[Vector3(off, WALL_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, h * 2.0 + 2.0)],
		[Vector3(-off, WALL_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, h * 2.0 + 2.0)],
		[Vector3(0, WALL_HEIGHT * 0.5, off), Vector3(h * 2.0 + 2.0, WALL_HEIGHT, WALL_THICKNESS)],
		[Vector3(0, WALL_HEIGHT * 0.5, -off), Vector3(h * 2.0 + 2.0, WALL_HEIGHT, WALL_THICKNESS)],
	]
	for i in 4:
		_walls[i].position = specs[i][0]
		(_walls[i].shape as BoxShape3D).size = specs[i][1]


## Hard clamp helper used by all actors (knockback, lunges, dodges, dashes).
func clamp_to_floor(p: Vector3, radius: float) -> Vector3:
	var lim := Game.tuning.arena_half_extent - radius
	return Vector3(clampf(p.x, -lim, lim), p.y, clampf(p.z, -lim, lim))


func _apply_floor_texture() -> void:
	var tex := AssetConfig.load_resource("environment", "floor_texture") as Texture2D
	if tex:
		var mat := (floor_mesh.mesh as BoxMesh).material as ShaderMaterial
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("floor_texture", tex)
		mat.set_shader_parameter("texture_tiles", float(AssetConfig.get_value("environment", "floor_texture_tiles", 1.0)))
