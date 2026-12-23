extends Node
## Pooled visual effects + hit feel (autoload "Fx").
## Every pool is built once in _ready; nothing is allocated per frame.
## Slashes, rings and sparks advance in GAME time (hit stop freezes them with the
## action); damage numbers and text pops use REAL time so they always read.
##
## Render priorities (transparent): blob shadows -10 < telegraph 0 < rings 10
## < slash trails 20 < sparks 30 < damage numbers 40.

const SLASH_SHADER := preload("res://shaders/slash_arc.gdshader")
const RING_SHADER := preload("res://shaders/ring.gdshader")
const SLASH_POOL := 10
const SLASH_SEGMENTS := 28
const RING_POOL := 8
const SPARK_POOL := 6
const SPARKS_PER_BURST := 24
const NUMBER_POOL := 32
const LEAVES_SCENE := preload("res://polish/Leaves.tscn")  ## Astra 33: Shiori's leaf motes
const LEAF_POOL := 4
const LEAF_RISE_TIME := 0.78
const NUMBER_PIXEL := 0.0045  ## world size of a number's pixel in the isometric view

const COLOR_RED := Color(0.96, 0.16, 0.26, 1.0)
const COLOR_VIOLET := Color(0.62, 0.26, 1.0, 1.0)
const COLOR_FINISHER := Color(1.0, 0.22, 0.45, 1.0)
const COLOR_GOLD := Color(1.0, 0.82, 0.35, 1.0)
const COLOR_WHITE := Color(1.0, 0.96, 0.98, 1.0)
const COLOR_HURT := Color(1.0, 0.45, 0.5, 1.0)  ## damage numbers on the hero
const COLOR_ENEMY_CRIT := Color(1.0, 0.58, 0.3, 1.0)  ## an enemy's crit on the hero
const COLOR_BLOCKED := Color(0.78, 0.88, 0.98, 1.0)
## Shiori healer palette (non-clashing with crit gold, Guardian white, Duelist ice).
const COLOR_JADE := Color(0.37, 0.91, 0.61, 1.0)  ## #5ee89c regular 12% heal
const COLOR_MINT := Color(0.55, 1.0, 0.75, 1.0)  ## #8dffbe emergency 40% heal
const COLOR_SEAFOAM := Color(0.65, 0.96, 0.83, 1.0)  ## #a6f5d4 Purify cleanse
const COLOR_JADE_OUTLINE := Color(0.06, 0.18, 0.13, 1.0)  ## #0f2d22 deep pine outline
const COLOR_DEFAULT_OUTLINE := Color(0.16, 0.06, 0.14, 1.0)

var _slash_mat: ShaderMaterial
var _slashes: Array[MeshInstance3D] = []
var _slash_t: Array[float] = []
var _slash_life: Array[float] = []
var _slash_vel: Array[Vector3] = []
var _slash_next := 0
var _arc_meshes := {}  # Vector3i(arc_deg, radius cm, width cm) -> ArrayMesh

var _ring_mat: ShaderMaterial
var _rings: Array[MeshInstance3D] = []
var _ring_t: Array[float] = []
var _ring_life: Array[float] = []
var _ring_next := 0

var _sparks: Array[CPUParticles3D] = []
var _spark_next := 0
var _spark_mesh: QuadMesh
var _spark_mesh_hidden: QuadMesh

var _numbers: Array[Label3D] = []
var _num_t: Array[float] = []
var _num_life: Array[float] = []
var _num_base: Array[Vector3] = []
var _num_scale: Array[float] = []
var _num_pop: Array[float] = []
var _num_rise: Array[float] = []
var _num_next := 0
var _last_us := 0

var _leaves: Array[MultiMeshInstance3D] = []
var _leaf_t: Array[float] = []
var _leaf_life: Array[float] = []
var _leaf_id: Array[int] = []
var _leaf_next := 0
var leaves_fired := 0  ## bursts since start; also the id of the latest one

var _rig: Node
const SHIELD_SPARK := preload("res://assets/fx/guard_spark.svg")
var _shield_sparks: CPUParticles3D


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
		_slash_vel.append(Vector3.ZERO)

	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING_SHADER
	_ring_mat.render_priority = 10
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	for i in RING_POOL:
		var r := MeshInstance3D.new()
		r.mesh = quad
		r.material_override = _ring_mat
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visible = false
		add_child(r)
		_rings.append(r)
		_ring_t.append(0.0)
		_ring_life.append(0.0)

	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark_mat.no_depth_test = true
	spark_mat.render_priority = 30
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.09, 0.09)
	spark_mesh.material = spark_mat
	_spark_mesh = spark_mesh
	_spark_mesh_hidden = spark_mesh.duplicate() as QuadMesh
	var hidden_mat := spark_mat.duplicate() as StandardMaterial3D
	hidden_mat.no_depth_test = false
	_spark_mesh_hidden.material = hidden_mat
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	var scl := Curve.new()
	scl.add_point(Vector2(0, 1.0))
	scl.add_point(Vector2(1, 0.2))
	for i in SPARK_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = SPARKS_PER_BURST
		p.lifetime = 0.38
		p.explosiveness = 1.0
		p.mesh = spark_mesh
		p.direction = Vector3(0, 0.6, -1)
		p.spread = 55.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 7.5
		p.gravity = Vector3(0, -9.0, 0)
		p.damping_min = 6.0
		p.damping_max = 10.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.scale_amount_curve = scl
		p.color_ramp = ramp
		p.local_coords = false
		add_child(p)
		_sparks.append(p)

	var star := spark_mat.duplicate() as StandardMaterial3D
	star.albedo_texture = SHIELD_SPARK
	star.no_depth_test = false
	var star_mesh := QuadMesh.new()
	star_mesh.size = Vector2(0.11, 0.11)
	star_mesh.material = star
	_shield_sparks = _sparks[0].duplicate() as CPUParticles3D
	_shield_sparks.mesh = star_mesh
	_shield_sparks.amount = 10
	_shield_sparks.lifetime = 0.24
	_shield_sparks.spread = 50.0
	_shield_sparks.initial_velocity_min = 1.6
	_shield_sparks.initial_velocity_max = 3.8
	_shield_sparks.color = Color(1.0, 0.86, 0.55, 0.8)
	add_child(_shield_sparks)

	for i in NUMBER_POOL:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.pixel_size = NUMBER_PIXEL
		l.font = HudKit.bold
		l.font_size = 64
		l.outline_size = 14
		l.outline_modulate = Color(0.16, 0.06, 0.14, 1)
		l.render_priority = 40
		l.outline_render_priority = 39
		l.visible = false
		add_child(l)
		_numbers.append(l)
		_num_t.append(0.0)
		_num_life.append(0.0)
		_num_base.append(Vector3.ZERO)
		_num_scale.append(1.0)
		_num_pop.append(0.6)
		_num_rise.append(0.55)

	for i in LEAF_POOL:
		var n := LEAVES_SCENE.instantiate() as MultiMeshInstance3D
		n.visible = false
		add_child(n)
		_leaves.append(n)
		_leaf_t.append(0.0)
		_leaf_life.append(0.0)
		_leaf_id.append(0)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	for i in SLASH_POOL:
		var mi := _slashes[i]
		if not mi.visible:
			continue
		_slash_t[i] += delta
		if _slash_vel[i] != Vector3.ZERO:
			mi.global_position += _slash_vel[i] * delta
		var p := _slash_t[i] / _slash_life[i]
		if p >= 1.0:
			mi.visible = false
		else:
			mi.set_instance_shader_parameter("progress", p)
	for i in RING_POOL:
		var r := _rings[i]
		if not r.visible:
			continue
		_ring_t[i] += delta
		var p := _ring_t[i] / _ring_life[i]
		if p >= 1.0:
			r.visible = false
		else:
			r.set_instance_shader_parameter("progress", p)
	for i in LEAF_POOL:
		var leaf := _leaves[i]
		if not leaf.visible:
			continue
		_leaf_t[i] += delta
		var p := _leaf_t[i] / _leaf_life[i]
		if p >= 1.0:
			leaf.visible = false
		else:
			(leaf.material_override as ShaderMaterial).set_shader_parameter("phase", p)
	for i in NUMBER_POOL:
		var l := _numbers[i]
		if not l.visible:
			continue
		_num_t[i] += real_dt
		var u := _num_t[i] / _num_life[i]
		if u >= 1.0:
			l.visible = false
			continue
		var pop := 1.0 + _num_pop[i] * (1.0 - smoothstep(0.0, 0.18, u))
		l.scale = Vector3.ONE * _num_scale[i] * pop
		l.global_position = _num_base[i] + Vector3(0, _num_rise[i] * ease(u, 0.4), 0)
		l.modulate.a = 1.0 - smoothstep(0.65, 1.0, u)
		l.outline_modulate.a = l.modulate.a


## Draws every kind of effect once at `at`, for a loading card: the first of each otherwise compiles its
## shader, and every letter of the numbers is painted, in the middle of a fight. The caller hides the screen.
func warm(at: Vector3) -> void:
	var was := process_mode
	process_mode = Node.PROCESS_MODE_ALWAYS  # the game stands still behind the card
	slash(at, Vector3.FORWARD, 1.0, 120.0, 0.4, COLOR_WHITE, 1.0)
	ring(at, 1.0, COLOR_WHITE, 1.0)
	sparks(at, Vector3.FORWARD, COLOR_WHITE)
	sparks(at, Vector3.FORWARD, COLOR_WHITE, 1.0, true)
	shield_sparks(at, Vector3.FORWARD)
	leaves(at, 8)
	text(at, HudKit.LETTERS, COLOR_WHITE)
	for i in 4:
		await get_tree().process_frame
	for pool: Array in [_slashes, _rings, _leaves, _numbers]:
		for n: Node3D in pool:
			n.visible = false
	for p: CPUParticles3D in _sparks + ([_shield_sparks] as Array[CPUParticles3D]):
		p.emitting = false
	process_mode = was


# ================================================================ slash arcs
## Crescent slash centred on `origin`, swinging around `forward`.
## mirror = swing the other way. Tilted toward the camera so it reads at 30 degrees.
## velocity != 0 makes it travel.
func slash(origin: Vector3, forward: Vector3, radius: float, arc_deg: float, width: float,
		color: Color, life: float, mirror := false, tilt := 0.55, velocity := Vector3.ZERO) -> void:
	var key := Vector3i(int(arc_deg), int(radius * 100.0), int(width * 100.0))
	if not _arc_meshes.has(key):
		_arc_meshes[key] = _build_arc(arc_deg, radius, width)
	var i := _slash_next
	_slash_next = (_slash_next + 1) % SLASH_POOL
	var mi := _slashes[i]
	mi.mesh = _arc_meshes[key]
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
	mi.set_instance_shader_parameter("traveling", 1.0 if velocity != Vector3.ZERO else 0.0)
	_slash_vel[i] = velocity
	mi.visible = true
	mi.reset_physics_interpolation()


# ================================================================ rings / sparks
## The height a ring lies at: 0 in the arena, the land under `pos` on a map.
func _floor(pos: Vector3) -> float:
	var ground := get_tree().get_first_node_in_group("arena") as WorldGround
	return ground.floor_y(pos) if ground else 0.0


func ring(pos: Vector3, size: float, color: Color, life := 0.35) -> void:
	var i := _ring_next
	_ring_next = (_ring_next + 1) % RING_POOL
	var r := _rings[i]
	# set whole (a fist impact turns its ring to face the camera)
	r.global_transform = Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), Vector3(pos.x, _floor(pos) + 0.04, pos.z))
	r.set_instance_shader_parameter("tint", color)
	r.set_instance_shader_parameter("progress", 0.0)
	_ring_t[i] = 0.0
	_ring_life[i] = maxf(life, 0.05)
	r.visible = true


## Burst of up to 24 sparks flying along `dir` (XZ), coloured `color`.
## `hidden`: bodies in front hide them (normally they are drawn over everything).
func sparks(pos: Vector3, dir: Vector3, color: Color, strength := 1.0, hidden := false) -> void:
	var p := _sparks[_spark_next]
	p.mesh = _spark_mesh_hidden if hidden else _spark_mesh
	_spark_next = (_spark_next + 1) % SPARK_POOL
	p.global_position = pos
	p.reset_physics_interpolation()
	var d := CombatMath.flat(dir).normalized()
	if d == Vector3.ZERO:
		d = Vector3.FORWARD
	p.direction = (d + Vector3(0, 0.55, 0)).normalized()
	p.spread = 50.0 if strength < 1.5 else 85.0
	p.initial_velocity_min = 2.5 * strength
	p.initial_velocity_max = 6.0 * strength
	var rig := _camera_rig()
	var k := 0.6 if rig and rig.is_ots() else 1.0  # closer to the lens: smaller flecks
	p.scale_amount_min = 0.6 * k
	p.scale_amount_max = 1.4 * k
	p.color = color
	p.restart()


## A hit on the raised shield. The shared sparks are untextured additive quads drawn over
## everything, which read as white squares flickering on the shield; these are soft pale gold
## stars that the shield and body can hide.
func shield_sparks(pos: Vector3, dir: Vector3) -> void:
	var p := _shield_sparks
	p.global_position = pos
	p.reset_physics_interpolation()
	var d := CombatMath.flat(dir).normalized()
	p.direction = ((d if d != Vector3.ZERO else Vector3.FORWARD) + Vector3(0, 0.55, 0)).normalized()
	p.restart()


## Bare-fist impact at the contact: a shock ring facing the camera and a short spray of
## sparks along the blow (the punches draw no slash crescent: they are fists).
func fist_impact(pos: Vector3, dir: Vector3, big := false) -> void:
	var to_cam := Vector3(0.6, 0.75, 0.6).normalized()
	var rig := _camera_rig()
	if rig and rig.camera:
		to_cam = (rig.camera.global_basis.z as Vector3).normalized()
	var side := to_cam.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var b := Basis(side, to_cam, side.cross(to_cam).normalized())
	var size := 0.5 if big else 0.36
	var i := _ring_next
	_ring_next = (_ring_next + 1) % RING_POOL
	var r := _rings[i]
	# a little toward the camera, so the body it hit doesn't hide half of it
	r.global_transform = Transform3D(b.scaled(Vector3(size, 1.0, size)), pos + to_cam * 0.12)
	var tint := COLOR_WHITE.lerp(COLOR_GOLD, 0.35 if big else 0.15)
	tint.a = 0.75 if big else 0.6  # additive: a full-strength ring hid the fighters
	r.set_instance_shader_parameter("tint", tint)
	r.set_instance_shader_parameter("progress", 0.0)
	_ring_t[i] = 0.0
	_ring_life[i] = 0.22 if big else 0.16
	r.visible = true
	sparks(pos, dir, COLOR_WHITE.lerp(COLOR_GOLD, 0.3), 1.1 if big else 0.7)


## Dash: a speed streak along the path and a dust kick at the start.
func dash(from: Vector3, dir: Vector3, distance: float, duration: float) -> void:
	var d := CombatMath.flat(dir).normalized()
	streak(from + Vector3(0, 0.35, 0), d, distance, 0.32, COLOR_WHITE.lerp(COLOR_VIOLET, 0.35), duration + 0.12)
	ring(from, 0.7, Color(0.85, 0.72, 0.55), 0.25)
	sparks(from + Vector3(0, 0.08, 0), -d, Color(0.9, 0.8, 0.62), 0.6)


## Straight ribbon from `origin` along `dir` (uses the slash pool and shader).
func streak(origin: Vector3, dir: Vector3, length: float, width: float, color: Color, life: float) -> void:
	var key := Vector3i(-1, int(length * 100.0), int(width * 100.0))
	if not _arc_meshes.has(key):
		_arc_meshes[key] = _build_ribbon(length, width)
	var i := _slash_next
	_slash_next = (_slash_next + 1) % SLASH_POOL
	var mi := _slashes[i]
	mi.mesh = _arc_meshes[key]
	var f := CombatMath.flat(dir).normalized()
	var b := Basis(f.cross(Vector3.UP).normalized(), Vector3.UP, -f)
	mi.global_transform = Transform3D(b, origin)
	mi.set_instance_shader_parameter("tint", color)
	mi.set_instance_shader_parameter("progress", 0.0)
	_slash_t[i] = 0.0
	_slash_life[i] = maxf(life, 0.02)
	mi.set_instance_shader_parameter("traveling", 0.0)
	_slash_vel[i] = Vector3.ZERO
	mi.visible = true
	mi.reset_physics_interpolation()


func spawn_puff(pos: Vector3) -> void:
	ring(pos, 2.4, COLOR_VIOLET, 0.6)
	sparks(pos + Vector3(0, 0.3, 0), Vector3.FORWARD, COLOR_VIOLET, 1.6)


# ================================================================ leaf motes
## A burst of `count` (up to 8) white-jade leaves rising around the floor point `pos`.
## Returns an id for stop_leaves.
func leaves(pos: Vector3, count: int) -> int:
	var i := _leaf_next
	for k in LEAF_POOL:  # a free emitter first, else the oldest
		var j := (_leaf_next + k) % LEAF_POOL
		if not _leaves[j].visible:
			i = j
			break
	_leaf_next = (i + 1) % LEAF_POOL
	var n := _leaves[i]
	n.global_position = pos
	n.multimesh.visible_instance_count = mini(count, n.multimesh.instance_count)
	var mat := n.material_override as ShaderMaterial
	mat.set_shader_parameter("phase", 0.0)
	leaves_fired += 1
	_leaf_id[i] = leaves_fired
	_leaf_t[i] = 0.0
	_leaf_life[i] = LEAF_RISE_TIME
	n.visible = true
	n.reset_physics_interpolation()
	return leaves_fired


## Cuts a burst short (does nothing once its emitter has been reused).
func stop_leaves(id: int) -> void:
	for i in LEAF_POOL:
		if _leaf_id[i] == id:
			_leaves[i].visible = false


## The bursts playing now: {id, count, position} each.
func active_leaves() -> Array:
	var out := []
	for i in LEAF_POOL:
		var n := _leaves[i]
		if n.visible:
			out.append({"id": _leaf_id[i], "count": n.multimesh.visible_instance_count,
					"position": n.global_position})
	return out


# ================================================================ numbers / text
func number(pos: Vector3, amount: float, crit := false, color := COLOR_WHITE) -> void:
	var txt := str(int(round(amount)))
	if not crit:
		text(pos, txt, color, 1.0, 0.7)
		return
	# gold unless the caller gave the crit its own colour (an enemy's crit on the hero)
	text(pos, txt + "!", COLOR_GOLD if color == COLOR_WHITE else color, 1.2, 0.8, 0.35)


## The quiet confirmation of a blocked hit: smaller, shorter and calmer than a number.
func blocked(pos: Vector3) -> void:
	text(pos, "Blocked", COLOR_BLOCKED, 0.68, 0.55, 0.15, 0.35, 0.06)


## Takes the "Blocked" texts off the screen.
func clear_blocked() -> void:
	for i in _numbers.size():
		if _numbers[i].visible and _numbers[i].text == "Blocked":
			_num_t[i] = _num_life[i]
			_numbers[i].visible = false


func guard_break(pos: Vector3) -> void:
	text(pos, "Guard Break!", COLOR_GOLD, 1.15, 1.0, 0.5, 0.35, 0.0)


func heal_number(pos: Vector3, amount: float, emergency := false) -> void:
	var txt := "+" + str(maxi(1, int(round(amount))))
	if emergency:
		text(pos, txt, COLOR_MINT, 1.18, 0.85, 0.42, 0.60, 0.12, COLOR_JADE_OUTLINE)
	else:
		text(pos, txt, COLOR_JADE, 0.90, 0.72, 0.28, 0.48, 0.14, COLOR_JADE_OUTLINE)


func cleansed(pos: Vector3) -> void:
	text(pos, "Cleansed", COLOR_SEAFOAM, 0.72, 0.60, 0.16, 0.38, 0.06, COLOR_JADE_OUTLINE)


func text(pos: Vector3, txt: String, color: Color, size := 1.0, life := 0.8,
		pop := 0.6, rise := 0.55, jitter := 0.15, outline := COLOR_DEFAULT_OUTLINE) -> void:
	var i := _num_next
	_num_next = (_num_next + 1) % NUMBER_POOL
	var l := _numbers[i]
	l.text = txt
	l.modulate = color
	# over the shoulder, numbers keep the isometric view's on-screen size at any depth, and the
	# hero's own step aside from the crosshair
	var rig := _camera_rig()
	var ots: bool = rig != null and rig.is_ots()
	l.fixed_size = ots
	l.pixel_size = NUMBER_PIXEL
	if ots:
		l.pixel_size = NUMBER_PIXEL * 2.0 * tan(deg_to_rad(Game.tuning.ots_fov_deg) * 0.5) / Game.tuning.camera_start_size
		var hero := get_tree().get_first_node_in_group("hero") as Node3D
		if hero and CombatMath.flat(pos - hero.global_position).length() < 0.3:
			pos += rig.ground_right() * 0.45
	l.outline_modulate = outline
	l.outline_modulate.a = 1.0
	_num_base[i] = pos + Vector3(randf_range(-jitter, jitter), 0.0, randf_range(-jitter, jitter))
	l.global_position = _num_base[i]
	_num_scale[i] = size
	_num_pop[i] = pop
	_num_rise[i] = rise
	_num_t[i] = 0.0
	_num_life[i] = life
	l.visible = true
	# Reused damage labels must start at the new contact on the first rendered frame.
	l.reset_physics_interpolation()


# ================================================================ hit feel
## The freeze on a hit; a killing blow pauses nothing, unless it is an explosive one.
func hit_stop(hit: HitInfo) -> void:
	var stop := hit.hitstop
	if hit.killed:
		stop = Impact.KILL_STOP if hit.strength == Impact.EXPLOSIVE else 0.0
	if stop > 0.0:
		TimeManager.request(&"hitstop", 0.03, stop, TimeManager.PRIO_HITSTOP)


## Shared by every damaging hit: hit stop, then the camera's push (the hero's blows) or shake, and zoom.
func hit_feel(hit: HitInfo) -> void:
	hit_stop(hit)
	if hit.strength == Impact.NONE:
		shake(hit.shake)
	else:
		push(hit.push_dir if hit.push_dir != Vector3.ZERO else hit.knock_dir, hit.strength, hit.contact)
	# a monster's crit does not zoom the camera in: only the hero's own crits do
	zoom_punch(maxf(Impact.ZOOM[hit.strength], Impact.CRIT_ZOOM if hit.is_crit and hit.kind in [&"combo", &"skill"] else 0.0))


## Visuals for a hero hit landing on an enemy.
func enemy_hit(target_pos: Vector3, hit: HitInfo) -> void:
	var p := hit.contact if hit.contact != Vector3.ZERO else target_pos + Vector3(0, 0.55, 0)
	var col := COLOR_FINISHER if hit.is_finisher else COLOR_RED
	sparks(p, hit.knock_dir, col.lerp(COLOR_WHITE, 0.35), 1.8 if hit.is_finisher else 1.0)
	ring(target_pos, 1.2 if hit.is_finisher else 0.8, col, 0.3)
	number(target_pos + Vector3(0, 1.25, 0), hit.damage, hit.is_crit)


## Pushes the camera along a blow landing at `at`; `strength` is an Impact one.
func push(dir: Vector3, strength: int, at: Vector3) -> void:
	var rig := _camera_rig()
	if rig:
		rig.push(dir, Impact.PUSH[strength], Impact.PUSH_TIME[strength], at)


func shake(amount: float) -> void:
	var rig := _camera_rig()
	if rig and amount > 0.0:
		rig.add_trauma(amount * Game.tuning.shake_scale)


func zoom_punch(amount: float) -> void:
	var rig := _camera_rig()
	if rig:
		rig.zoom_punch(amount)


## Builds every effect once (off-screen) so its shader compiles at load, not on first hit.
func prewarm(at: Vector3) -> void:
	var hidden := at + Vector3(0, -60, 0)
	slash(hidden, Vector3.FORWARD, 1.5, 130.0, 0.4, COLOR_RED, 0.05)
	ring(hidden, 1.0, COLOR_RED, 0.05)
	sparks(hidden, Vector3.FORWARD, COLOR_RED)
	fist_impact(hidden, Vector3.FORWARD)
	text(hidden, "0", COLOR_WHITE, 1.0, 0.05)
	stop_leaves(leaves(hidden, 8))
	streak(hidden, Vector3.FORWARD, 2.6, 0.32, COLOR_WHITE, 0.05)


## Builds an arc mesh ahead of time so the first swing does not pay for it.
func warm_arc(radius: float, arc_deg: float, width: float) -> void:
	var key := Vector3i(int(arc_deg), int(radius * 100.0), int(width * 100.0))
	if not _arc_meshes.has(key):
		_arc_meshes[key] = _build_arc(arc_deg, radius, width)


func _camera_rig() -> Node:
	if _rig == null or not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig")
	return _rig


## Flat ribbon along -Z from 0 to `length`, `width` wide, tapered at both ends.
func _build_ribbon(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for s in n:
		var u0 := float(s) / n
		var u1 := float(s + 1) / n
		var w0 := width * 0.5 * pow(sin(u0 * PI), 0.5) + 0.01
		var w1 := width * 0.5 * pow(sin(u1 * PI), 0.5) + 0.01
		var z0 := -u0 * length
		var z1 := -u1 * length
		st.set_uv(Vector2(u0, 0)); st.add_vertex(Vector3(-w0, 0, z0))
		st.set_uv(Vector2(u0, 1)); st.add_vertex(Vector3(w0, 0, z0))
		st.set_uv(Vector2(u1, 1)); st.add_vertex(Vector3(w1, 0, z1))
		st.set_uv(Vector2(u0, 0)); st.add_vertex(Vector3(-w0, 0, z0))
		st.set_uv(Vector2(u1, 1)); st.add_vertex(Vector3(w1, 0, z1))
		st.set_uv(Vector2(u1, 0)); st.add_vertex(Vector3(-w1, 0, z1))
	return st.commit()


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
