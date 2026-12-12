extends Node
## Pooled visual effects + hit feel (autoload "Fx").
## Nothing here creates nodes per frame: all pools are built once in _ready.
## Effects advance in GAME time, so hit stop freezes them with the action.

const SLASH_SHADER := preload("res://shaders/slash_arc.gdshader")
const SLASH_POOL := 10
const SLASH_SEGMENTS := 28

const COLOR_RED := Color(0.96, 0.16, 0.26, 1.0)
const COLOR_VIOLET := Color(0.62, 0.26, 1.0, 1.0)
const COLOR_FINISHER := Color(1.0, 0.22, 0.45, 1.0)

var _slash_mat: ShaderMaterial
var _slashes: Array[MeshInstance3D] = []
var _slash_t: Array[float] = []
var _slash_life: Array[float] = []
var _slash_next := 0
var _arc_meshes := {}  # "arc_deg:radius:width" -> ArrayMesh

var _rig: Node


func _ready() -> void:
	_slash_mat = ShaderMaterial.new()
	_slash_mat.shader = SLASH_SHADER
	_slash_mat.render_priority = 20
	for i in SLASH_POOL:
		var mi := MeshInstance3D.new()
		mi.material_override = _slash_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_slashes.append(mi)
		_slash_t.append(0.0)
		_slash_life.append(0.0)


func _process(delta: float) -> void:
	for i in SLASH_POOL:
		var mi := _slashes[i]
		if not mi.visible:
			continue
		_slash_t[i] += delta
		var p := _slash_t[i] / _slash_life[i]
		if p >= 1.0:
			mi.visible = false
		else:
			mi.set_instance_shader_parameter("progress", p)


## Spawns a crescent slash centred on `origin`, swinging around `forward`.
## mirror = swing the other way. Tilted toward the camera so it reads at 30 degrees.
func slash(origin: Vector3, forward: Vector3, radius: float, arc_deg: float, width: float,
		color: Color, life: float, mirror := false, tilt := 0.55) -> void:
	var key := "%d:%.2f:%.2f" % [int(arc_deg), radius, width]
	if not _arc_meshes.has(key):
		_arc_meshes[key] = _build_arc(arc_deg, radius, width)
	var i := _slash_next
	_slash_next = (_slash_next + 1) % SLASH_POOL
	var mi := _slashes[i]
	mi.mesh = _arc_meshes[key]
	# plane normal leans from straight up toward the camera
	var to_cam := Vector3(0.7071, 0.0, 0.7071)
	var rig := _camera_rig()
	if rig and rig.camera:
		var z: Vector3 = rig.camera.global_basis.z
		to_cam = Vector3(z.x, 0.0, z.z).normalized()
	var n := (Vector3.UP + to_cam * tilt).normalized()
	var f := CombatMath.flat(forward).normalized()
	f = (f - n * f.dot(n)).normalized()
	var r := f.cross(n).normalized()
	var b := Basis(r, n, -f)
	if mirror:
		b.x = -b.x
	mi.global_transform = Transform3D(b, origin)
	mi.set_instance_shader_parameter("tint", color)
	mi.set_instance_shader_parameter("progress", 0.0)
	_slash_t[i] = 0.0
	_slash_life[i] = maxf(life, 0.02)
	mi.visible = true


## Hit feedback shared by every attack: hit stop + camera shake.
func hit_feel(hit: HitInfo) -> void:
	var t := Game.tuning
	if hit.hitstop > 0.0:
		TimeManager.request(&"hitstop", 0.03, hit.hitstop, TimeManager.PRIO_HITSTOP)
	shake(hit.shake)


func shake(amount: float) -> void:
	var rig := _camera_rig()
	if rig and amount > 0.0:
		rig.add_trauma(amount * Game.tuning.shake_scale)


## Builds every effect once so its shader compiles at load, not on first hit.
func prewarm(at: Vector3) -> void:
	slash(at + Vector3(0, -50, 0), Vector3.FORWARD, 1.5, 130.0, 0.4, COLOR_RED, 0.05)


func _camera_rig() -> Node:
	if _rig == null or not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig")
	return _rig


## Ring sector in the XZ plane around -Z, tapered at both ends (crescent).
func _build_arc(arc_deg: float, radius: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_deg) * 0.5
	var prev_in := Vector3.ZERO
	var prev_out := Vector3.ZERO
	var prev_u := 0.0
	for s in SLASH_SEGMENTS + 1:
		var u := float(s) / SLASH_SEGMENTS
		var ang := lerpf(half, -half, u)  # start on the right (+X), sweep to the left
		var dir := Vector3(sin(ang), 0.0, -cos(ang))
		var w := width * pow(sin(u * PI), 0.6) + 0.01
		var p_in := dir * (radius - w)
		var p_out := dir * radius
		if s > 0:
			st.set_uv(Vector2(prev_u, 0)); st.add_vertex(prev_in)
			st.set_uv(Vector2(prev_u, 1)); st.add_vertex(prev_out)
			st.set_uv(Vector2(u, 1)); st.add_vertex(p_out)
			st.set_uv(Vector2(prev_u, 0)); st.add_vertex(prev_in)
			st.set_uv(Vector2(u, 1)); st.add_vertex(p_out)
			st.set_uv(Vector2(u, 0)); st.add_vertex(p_in)
		prev_in = p_in
		prev_out = p_out
		prev_u = u
	return st.commit()
