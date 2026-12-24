class_name R1Npc
extends Node3D
## One townsperson: model with a near and a far mesh, set piece, contact shadow, glow and a small routine.
## Works at the role action, greets the hero once on approach, keeps working with glances at them, talks on F.

const NEAR := 6.0       ## the closest person inside this distance gets the full model; everyone else the far mesh
const GREET := 4.6
const REACH := 2.4      ## F works inside this distance
const GREET_AGAIN := 25.0
const FAR_STEP := 1.0 / 30.0 ## people outside NEAR think and move 30 times a second
const NEAR_STEP := 1.0 / 62.0 ## the near one at most 60
const TURN := 1.05      ## how far a townsperson with no work table turns the body (rad); in a talk, all the way
const NECK := 0.95      ## how far the head turns past the body (rad)

var id := ""
var data := {}
var state := "work"
var in_reach := false
var late := 0.0           ## time since the last tick
var lead := false        ## the closest person to the hero (set by R1Npcs): full model and outline
var distance := 99.0

var _model: Node3D
var _skel: Skeleton3D
var _anim: AnimationPlayer
var _near: MeshInstance3D
var _far: MeshInstance3D
var _lamp: MeshInstance3D
var _puff: CPUParticles3D
var _bones := {}
var _wait := 0.0
var _step := 0
var _seen := -99.0
var _clock := 0.0
var _look := 0.0
var _want := 0.0
var _last := 0.0
var _due := 0.0
var _eye: VisibleOnScreenNotifier3D
var _set: Node3D
var _pads: MeshInstance3D
var _glows: Array[MeshInstance3D] = []
var still := false       ## measuring only: hold the pose


func setup(key: String, info: Dictionary, skin: Material, far_skin: Material, set_skin: Material, disc: Material, halo: Shader) -> void:
	id = key
	data = info
	name = key.capitalize()
	position = Vector3(info.pos[0], info.pos[1], info.pos[2])
	rotation.y = deg_to_rad(info.yaw)
	_model = (load("res://npcs/%s.glb" % key) as PackedScene).instantiate()
	add_child(_model)
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.lod_bias = 128.0
		m.extra_cull_margin = 0.5
		if String(m.name).ends_with("_far"): _far = m
		else: _near = m
	_near.material_override = skin          # outlined on Medium and High
	_far.material_override = far_skin
	var table: Node3D = (load("res://npcs/%s_set.glb" % key) as PackedScene).instantiate()
	add_child(table)
	_set = table
	for m: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
		m.material_override = set_skin
		m.lod_bias = 128.0
	var pads: Array[Rect2] = [Rect2(-0.475, -0.4, 0.95, 0.8)]
	for s: Array in info.solids:
		var pad := Vector2(s[2], s[3]) * 1.35 + Vector2.ONE * 0.12
		pads.append(Rect2(Vector2(s[0], s[1]) - pad * 0.5, pad))
		_solid(Vector2(s[0], s[1]), Vector2(s[2], s[3]))
	_shadow(pads, disc)
	_solid(Vector2.ZERO, Vector2(0.42, 0.42))
	_eye = VisibleOnScreenNotifier3D.new()
	_eye.aabb = AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 1.8, 1.6))
	add_child(_eye)
	for h: Array in info.halos:
		_glow(halo, Color(h[4]), h[3]).position = Vector3(h[0], h[1], h[2])
	if info.has("lamp"):
		_lamp = _glow(halo, Color(info.lamp.tint), info.lamp.size)
	if info.has("hits"):
		_puff = _chips(Color("ffc46a") if key == "haru" else Color("f0d8ac"), key == "haru")
		_puff.position = Vector3(info.hit_at[0], info.hit_at[1], info.hit_at[2])
	for b: String in ["neck", "Head", "head_end", "headfront"]:
		_bones[b] = _skel.find_bone(b)
	for c: String in ["idle", "talk", info.action]:
		_anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.mixer_applied.connect(_turn_head)
	_begin_work()
	_anim.seek(hash(key) % 100 * 0.02, true)
	_last = _anim.current_animation_position
	_near.visible = false


## Top of the person, or of the leaf when Shiori sends it up, so the name never covers it.
func height() -> float:
	if _lamp and data.lamp.bone == "headfront": return maxf(data.height, _lamp.global_position.y - global_position.y + 0.18)
	return data.height


## The routine: mostly the role action. With the hero beside them, idle and work take turns.
func _begin_work() -> void:
	state = "work"
	_step += 1
	var rest := _step % 2 == 0 if in_reach else _step % 3 == 0
	var clip: String = "idle" if rest else data.action
	_play(clip, 0.35)
	_wait = _anim.get_animation(clip).length * (1.0 if clip == "idle" or _anim.current_animation_length > 4.0 else 2.0)


func _play(clip: String, blend := 0.28) -> void:
	var same := _anim.current_animation == clip
	_anim.play(clip, blend)
	_last = _anim.current_animation_position if same else 0.0


## Called by the root every frame with the hero's position. `dt` 0 = place only.
func tick(hero: Vector3, dt: float) -> void:
	var to := hero - global_position
	distance = Vector2(to.x, to.z).length()
	var close := lead and distance < NEAR + (0.5 if _near.visible else 0.0)
	_near.visible = close
	_far.visible = not close
	var level := absf(to.y) < 1.6
	var was := in_reach
	in_reach = distance < REACH + (0.2 if was else 0.0) and level
	_clock += dt
	_wait -= dt
	var aware := distance < GREET + (0.6 if _clock - _seen < 0.5 else 0.0) and absf(to.y) < 2.5
	match state:
		"work":
			if aware and _clock - _seen > GREET_AGAIN:
				state = "greet"
				_play("greet", 0.22)
				_wait = _anim.get_animation("greet").length - 0.1
			elif in_reach and not was:
				_step = 1 # stop and look up when the hero steps in
				_begin_work()
			elif _wait <= 0.0:
				_begin_work()
		"greet":
			if _wait <= 0.0:
				_step = 1 if in_reach else 0
				_begin_work()
	if aware or state != "work": _seen = _clock
	# Look at the hero: all the time in a rest, a greeting or a talk, and in short glances while the hands are busy.
	# The body turns too when no table is in the way.
	var yaw := wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
	var busy: bool = state == "work" and _anim.current_animation == data.action
	var watching := aware and distance > 0.4
	var facing: bool = watching and data.free and (in_reach or state != "work")
	var body := _body_yaw(yaw) if facing else 0.0
	if absf(_model.rotation.y - body) > 0.001:
		_model.rotation.y = lerp_angle(_model.rotation.y, body, 1.0 - exp(-dt * 5.0))
	var much := (0.7 if fposmod(_clock, 5.0) < 1.5 else 0.0) if busy else 1.0
	_want = clampf(wrapf(yaw - _model.rotation.y, -PI, PI), -NECK, NECK) * much if watching and (absf(yaw) < 2.4 or state == "talk") else 0.0
	_look = lerpf(_look, _want, 1.0 - exp(-dt * 6.0))
	_due += dt
	if _eye.is_on_screen() and not still and _due >= (NEAR_STEP if close else FAR_STEP - 0.002):
		var skipped := _due > 0.2 # was off screen: no sparks for hits nobody saw
		_anim.advance(_due)
		_due = 0.0
		if _puff and busy and _anim.current_animation == data.action:
			var t := _anim.current_animation_position
			for h: float in data.hits:
				if not skipped and _last < h and t >= h: _puff.restart()
			_last = t


func _body_yaw(yaw: float) -> float:
	return yaw if state == "talk" and not backed() else clampf(yaw, -TURN, TURN)


## Something of their own stands behind them (Sachi's net, Yuzu's washing): they don't turn their back on you for it.
func backed() -> bool:
	return data.solids.any(func(s: Array) -> bool: return s[1] < -0.3)


## Which way their face looks in a talk with someone at `hero` (radians on the map), once they have turned.
func talk_yaw(hero: Vector3) -> float:
	var to := hero - global_position
	var yaw := wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
	var most := NECK + (0.0 if not data.free else (TURN if backed() else PI))
	return rotation.y + clampf(yaw, -most, most)


## What they work with, for the camera: it may stand before their face.
func things() -> Array:
	return _set.find_children("*", "MeshInstance3D", true, false)


func is_near() -> bool:
	return _near.visible


func warm(on: bool) -> void:
	_near.visible = on
	_far.visible = true
	if _puff: _puff.emitting = on


## Measuring only.
func show_parts(glow: bool, pads: bool, props: bool, person: bool) -> void:
	for g in _glows: g.visible = glow
	_pads.visible = pads
	_set.visible = props
	_model.visible = person


## Talks until stop_talk(), so it lasts as long as the dialogue or shop window does.
func talk() -> void:
	state = "talk"
	_seen = _clock
	_play("talk")


func stop_talk() -> void:
	if state != "talk": return
	_step = 1
	_begin_work()


## After the clip has posed the bones: add the look to the neck and head, and keep the free props where they were.
func _turn_head() -> void:
	if absf(_look) > 0.004:
		var keep := {}
		for b: String in ["head_end", "headfront"]:
			keep[b] = _skel.get_bone_global_pose(_bones[b])
		for b: String in ["neck", "Head"]:
			var i: int = _bones[b]
			var g := _skel.get_bone_global_pose(i)
			var p := _skel.get_bone_global_pose(_skel.get_bone_parent(i))
			var turned := Basis(Vector3.UP, _look * (0.35 if b == "neck" else 0.65)) * g.basis
			_skel.set_bone_pose_rotation(i, (p.basis.inverse() * turned).get_rotation_quaternion())
		var head := _skel.get_bone_global_pose(_bones["Head"]).affine_inverse()
		for b: String in keep:
			if keep[b].basis.determinant() > 1e-9: _skel.set_bone_pose(_bones[b], head * keep[b])
	if _lamp:
		var at := _skel.get_bone_global_pose(_bones[data.lamp.bone])
		_lamp.global_position = _skel.global_transform * (at.origin - Vector3(0, data.lamp.drop, 0))


## Every contact shadow of this person in one mesh, so it is one draw.
func _shadow(pads: Array[Rect2], mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in pads:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3.UP)
			st.set_uv(c)
			st.add_vertex(Vector3(r.position.x + r.size.x * c.x, 0.021, r.position.y + r.size.y * c.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	_pads = m
	m.material_override = mat
	add_child(m)


func _glow(shader: Shader, tint: Color, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tint", tint)
	m.material_override = mat
	_glows.append(m)
	add_child(m)
	return m


func _solid(at: Vector2, size: Vector2) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.2, size.y)
	shape.shape = box
	body.position = Vector3(at.x, 0.6, at.y)
	body.add_child(shape)
	add_child(body)


func _chips(tint: Color, spark: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.022 if spark else 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = tint
	q.material = mat
	p.mesh = q
	p.emitting = false
	p.one_shot = true
	p.amount = 9 if spark else 6
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0.3)
	p.spread = 62.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 2.1
	p.gravity = Vector3(0, -6.0, 0)
	add_child(p)
	return p
