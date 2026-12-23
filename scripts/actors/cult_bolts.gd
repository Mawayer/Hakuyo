class_name CultBolts
extends MultiMeshInstance3D
## The bolts casters and summoners throw. A bolt flies straight along the lane its warning showed, so a step
## aside is enough; it stops at a wall, a raised shield or a body, and goes out when its caster falls.
## All of them are one draw call (owned by Fx), drawn with the sparks' shader.

const SPEED := 9.0  ## m/s
const RADIUS := 0.1  ## m, what counts for a hit
const RANGE := 7.0  ## m from the caster
const FADE := 0.9  ## m before the end over which it shrinks away
const MUZZLE := 0.3  ## m before the caster's middle where it starts
const MOST := 12
const PARTS := 4  ## drawn per bolt: tail, body, glint, light on the floor
const WALLS := 1

class Bolt:
	var caster: Monster
	var target: Node3D
	var was: Vector3
	var at: Vector3
	var dir: Vector3
	var left: float
	var color: Color
	var mote := 0.0  # m to the next spark it sheds
	var dodged := false

var flying: Array[Bolt] = []


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hit_sparks.gdshader")
	mat.render_priority = 29
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST * PARTS
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	visible = false


## Along `flat_dir` on the ground, up or down to the height of the target's chest.
func throw(caster: Monster, target: Node3D, flat_dir: Vector3, color: Color) -> void:
	if flying.size() >= MOST:
		flying.pop_front()
	var b := Bolt.new()
	b.caster = caster
	b.target = target
	var run := maxf(CombatMath.flat(target.global_position - caster.global_position).length(), 1.0)
	b.dir = (flat_dir * run + Vector3.UP * (target.global_position.y - caster.global_position.y)).normalized()
	b.at = caster.global_position + Vector3.UP * Monster.CHEST_HEIGHT + b.dir * MUZZLE
	b.was = b.at
	b.left = RANGE - MUZZLE
	b.color = color
	flying.append(b)
	Fx.hits.add(HitSparks.STAR, b.at, Vector3.ZERO, Vector2.ONE * 0.34, 0.16, color)


func _physics_process(delta: float) -> void:
	for i in range(flying.size() - 1, -1, -1):
		if not _fly(flying[i], delta):
			flying.remove_at(i)


## One tick. False when it is over.
func _fly(b: Bolt, delta: float) -> bool:
	if not is_instance_valid(b.caster) or not b.caster.is_inside_tree():
		return false
	if b.caster.state == Monster.State.DEAD:
		Fx.hits.shards(b.at, b.dir, 1.2, 6, Vector2(0.6, 1.8), Vector2(0.018, 0.06), 0.3, b.color)
		return false
	b.was = b.at
	b.at += b.dir * minf(SPEED * delta, b.left)
	b.left -= SPEED * delta
	var way := PhysicsRayQueryParameters3D.create(b.was, b.at, WALLS)
	var wall := get_world_3d().direct_space_state.intersect_ray(way)
	if not wall.is_empty():
		b.at = wall.position
	if not b.dodged and is_instance_valid(b.target):
		var hit := _touch(b)
		if not hit.is_empty():
			if b.caster.bolt_lands(b.target, hit[0], hit[1]) != &"evaded":
				return false
			b.dodged = true  # it flies on, but it had its chance
	if not wall.is_empty():
		Fx.sparks(b.at, -b.dir, b.color, 0.6)
		return false
	b.mote -= SPEED * delta
	if b.mote <= 0.0:
		b.mote = 0.45
		Fx.hits.add(HitSparks.STAR, b.at, b.dir * 1.2, Vector2.ONE * 0.05, 0.26, b.color)
	return b.left > 0.0


## Where this tick's flight meets the target: [point, on the shield], or [].
func _touch(b: Bolt) -> Array:
	var disc: Array = b.target.shield_disc() if b.target.has_method("shield_disc") else []
	if not disc.is_empty():
		var on: Variant = Hitbox.sweep_disc(b.was, b.was, b.at, b.at, RADIUS, disc[0], disc[1], disc[2])
		if on != null:
			return [on, true]
	var body: Array = b.target.hurt_capsule()
	var at: Variant = Hitbox.sweep(b.was, b.was, b.at, b.at, RADIUS, body[0], body[1], body[2])
	return [] if at == null else [at, false]


func _process(_delta: float) -> void:
	visible = not flying.is_empty()
	if not visible:
		return
	var between := Engine.get_physics_interpolation_fraction()
	for i in flying.size():
		var b := flying[i]
		var at := b.was.lerp(b.at, between)
		var k := clampf(b.left / FADE, 0.0, 1.0)
		var beat := 1.0 + 0.16 * sin((RANGE - b.left) * 9.0)
		_part(i * PARTS, HitSparks.SHARD, at - b.dir * 0.34, b.dir, Vector2(0.11, 0.66) * k, Color(b.color, 0.6))
		_part(i * PARTS + 1, HitSparks.SHARD, at - b.dir * 0.06, b.dir, Vector2(0.15, 0.36) * k, b.color)
		_part(i * PARTS + 2, HitSparks.STAR, at, b.dir, Vector2.ONE * 0.19 * k * beat, b.color)
		_part(i * PARTS + 3, HitSparks.GLOW, Vector3(at.x, Fx.floor_y(at) + 0.05, at.z), b.dir, Vector2.ONE * 0.55 * k, Color(b.color, 0.55))
	multimesh.visible_instance_count = flying.size() * PARTS


## The sparks' shader at age 0: it stays where it is put. 1.6 m/s along `dir` only turns and stretches a shard to its full length.
func _part(i: int, kind: int, at: Vector3, dir: Vector3, half: Vector2, color: Color) -> void:
	multimesh.set_instance_transform(i, Transform3D(dir * 1.6, Vector3(half.x, half.y, 1.0), Vector3(0.0, kind, 0.0), at))
	multimesh.set_instance_color(i, color)
