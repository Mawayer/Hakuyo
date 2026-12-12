class_name CharacterVisual
extends Node3D
## "Visual" pivot of an actor. Loads the model listed in config/assets.cfg
## (section = config_section) or builds a primitive chibi placeholder.
## Applies the toon material and exposes flash / dissolve per instance.

@export var config_section := "hero"
@export_enum("hero", "monster") var placeholder_kind := "hero"
## Height of the pivot (rotations for rolls/leans happen around mid-body, not the feet).
@export var pivot_height := 0.45

var model_root: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var is_placeholder := true
var _geoms: Array[GeometryInstance3D] = []


func _ready() -> void:
	var scene := AssetConfig.load_resource(config_section, "model") as PackedScene
	if scene:
		model_root = scene.instantiate() as Node3D
		if model_root:
			is_placeholder = false
			add_child(model_root)
			model_root.rotation_degrees.y = float(AssetConfig.get_value(config_section, "facing_offset_deg", 180.0))
			model_root.scale = Vector3.ONE * float(AssetConfig.get_value(config_section, "scale", 1.0))
			_apply_toon(model_root)
			skeleton = _find(model_root, "Skeleton3D") as Skeleton3D
			anim_player = _find(model_root, "AnimationPlayer") as AnimationPlayer
	if model_root == null:
		model_root = _build_placeholder()
		add_child(model_root)
	position.y = pivot_height
	model_root.position.y = -pivot_height


func set_flash(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("flash", v)


func set_dissolve(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("dissolve", v)


# ---------------------------------------------------------------- model
func _apply_toon(root: Node) -> void:
	var cache := {}
	for n in _all_children(root):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			var tex: Texture2D = null
			var col := Color.WHITE
			if src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
				col = (src as BaseMaterial3D).albedo_color
			var key := [tex, col]
			if not cache.has(key):
				cache[key] = Game.make_toon_material(tex, col)
			mi.set_surface_override_material(s, cache[key])
		_geoms.append(mi)


func _all_children(n: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all_children(c))
	return out


func _find(n: Node, type_name: String) -> Node:
	for c in _all_children(n):
		if c.is_class(type_name):
			return c
	return null


# ---------------------------------------------------------------- placeholder
func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	root.name = "Placeholder"
	if placeholder_kind == "monster":
		_build_monster(root)
	else:
		_build_hero(root)
	return root


func _part(root: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Game.make_toon_material(null, color)
	root.add_child(mi)
	_geoms.append(mi)
	return mi


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return m


## Chibi hero stand-in (~1.2 m). Forward is -Z.
func _build_hero(root: Node3D) -> void:
	var dark := Color(0.2, 0.18, 0.19)
	var tunic := Color(0.28, 0.25, 0.25)
	var skin := Color(0.98, 0.84, 0.75)
	var hair := Color(0.9, 0.9, 0.93)
	var red := Color(0.78, 0.2, 0.16)
	for sx in [-1.0, 1.0]:
		_part(root, _capsule(0.075, 0.32), Vector3(0.08 * sx, 0.16, 0), dark)
		_part(root, _capsule(0.06, 0.3), Vector3(0.24 * sx, 0.46, 0), tunic, Vector3(0, 0, 38 * sx))
		_part(root, _sphere(0.055), Vector3(0.33 * sx, 0.34, 0), skin)
	_part(root, _cyl(0.15, 0.23, 0.36), Vector3(0, 0.45, 0), tunic)
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.09
	scarf.outer_radius = 0.17
	_part(root, scarf, Vector3(0, 0.64, 0), red)
	_part(root, BoxMesh.new(), Vector3(-0.07, 0.5, 0.15), red, Vector3(10, 0, 0), Vector3(0.09, 0.25, 0.04))
	_part(root, _sphere(0.3), Vector3(0, 0.93, 0), skin)
	_part(root, _sphere(0.315), Vector3(0, 0.99, 0.06), hair, Vector3.ZERO, Vector3(1.0, 0.92, 1.0))
	for sx in [-1.0, 1.0]:
		_part(root, _sphere(0.05), Vector3(0.1 * sx, 0.9, -0.265), Color(0.62, 0.38, 0.1))


## Chibi cultist stand-in (~1.1 m). Forward is -Z.
func _build_monster(root: Node3D) -> void:
	var cloak := Color(0.25, 0.22, 0.23)
	var trim := Color(0.75, 0.2, 0.18)
	var bone := Color(0.95, 0.93, 0.88)
	for sx in [-1.0, 1.0]:
		_part(root, _capsule(0.07, 0.24), Vector3(0.08 * sx, 0.12, 0), cloak)
		_part(root, _sphere(0.06), Vector3(0.3 * sx, 0.36, -0.02), cloak)
	_part(root, _cyl(0.14, 0.33, 0.6), Vector3(0, 0.42, 0), cloak)
	_part(root, _sphere(0.31), Vector3(0, 0.88, 0.02), cloak, Vector3.ZERO, Vector3(1.0, 1.08, 1.0))
	_part(root, _sphere(0.22), Vector3(0, 0.86, -0.12), bone, Vector3.ZERO, Vector3(1.0, 1.0, 0.75))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.28
	_part(root, ring, Vector3(0, 0.88, -0.17), trim, Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		_part(root, _sphere(0.055), Vector3(0.08 * sx, 0.88, -0.27), Color(0.08, 0.06, 0.08))
