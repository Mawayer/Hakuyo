extends MeshInstance3D
## One translucent mesh for the two specials. World space, driven by the pose clock.
const N := 128
const GOLD := Color("ffc251")
const IVORY := Color("fffbd9")
const FIRE := Color("ff811c")
var surface := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var bounds := PackedFloat32Array()
var mode := &""
var age := 0.0
var origin := Vector3.ZERO
var radius := 1.0
var rim := Vector3.ZERO
var trail_angle := 0.0
var swept := 0.0
var hits: Array[Vector3] = []
var times: Array[float] = []
var draw_effects := true
var buckler := ConvexPolygonShape3D.new()
var contact := PhysicsShapeQueryParameters3D.new()
var tuck := Vector3.ZERO
var h: Hero

func _ready() -> void:
	h = get_parent() as Hero
	process_physics_priority = 80
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = surface
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.render_priority = 19
	bounds.resize(N)
	# The prop mesh lives in hand space. Cache its hull once, with scale baked in.
	var holder := h.visual._shield_holder
	if holder == null: return
	var points := PackedVector3Array()
	for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		var local := holder.transform * holder.global_transform.affine_inverse() * mi.global_transform
		for i in mi.mesh.get_surface_count():
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in vs:
				points.append(local * v * h.visual.skeleton.global_basis.get_scale().x)
	if not points.is_empty():
		buckler.points = points
		contact.shape = buckler
		contact.margin = 0.004
		contact.collision_mask = 1 | 4

func _fit_pose(delta: float) -> void:
	var vis := h.visual
	if h.state != Hero.State.COUNTER or not contact.shape:
		if tuck != Vector3.ZERO:
			tuck = tuck.move_toward(Vector3.ZERO, delta * 1.5)
			vis.position = Vector3.UP * vis.position.y + tuck
		return
	var sk := vis.skeleton
	var tx := (sk.global_transform * sk.get_bone_global_pose(vis._shield_bone)).orthonormalized()
	tx.origin -= h.global_basis * tuck
	# Retract the stance by the minimum distance needed to clear the hand-held prop.
	var space := get_world_3d().direct_space_state
	var shift := Vector3.ZERO
	var center: Vector3 = vis.shield_disc()[0] - h.global_basis * tuck
	var back := CombatMath.flat(h.global_position - center).normalized()
	for i in 20:
		contact.transform = tx.translated(shift)
		if space.intersect_shape(contact, 1).is_empty(): break
		shift += back * 0.01
	var desired := h.global_basis.inverse() * shift
	tuck = desired if desired.length() >= tuck.length() else tuck.move_toward(desired, delta * 1.6)
	vis.position = Vector3.UP * vis.position.y + tuck

func burst(p: Vector3) -> void:
	hits.append(p)
	times.append(age)

func _bursts() -> void:
	for j in hits.size():
		var t := (age - times[j]) / 0.17
		if t > 1.0: continue
		for i in 13:
			var d := (_dir(TAU*i/13) + Vector3.UP*(0.28 + sin(i*3.9))).normalized()
			var p := hits[j] + d*(0.055+t*(0.21+0.14*sin(i*4.23)))
			_spark(p, d*0.15*(1.0-t),0.021*(1.0-t),_tint(IVORY if i%3 else GOLD),1.0-t)

func wind_up() -> void:
	twin = h.role == Hero.Role.SWORDSMAN
	mode = &"charge"
	age = 0.0

func _limit(at: Vector3, reach: float, height: float) -> void:
	hits.clear()
	times.clear()
	origin = at
	radius = reach
	var start := origin + Vector3.UP * height
	var ray := PhysicsRayQueryParameters3D.create(start, start, 1)
	ray.hit_from_inside = true
	var space := get_world_3d().direct_space_state
	for i in N:
		ray.to = start + _dir(TAU * i / N) * radius
		var result := space.intersect_ray(ray)
		bounds[i] = radius if result.is_empty() else maxf(0.0, start.distance_to(result.position) - 0.018)

## Gold effects turn silver-cyan for the two swords (until weapon awakening restores kintsugi gold).
func _tint(c: Color) -> Color:
	if not twin or (h and h.weapon_awakened):
		return c
	if c == IVORY:
		return Hero.SILVER
	if c == GOLD:
		return Hero.ICE
	return Color("1384de")


func release(at: Vector3, reach: float) -> void:
	twin = h.role == Hero.Role.SWORDSMAN
	mode = &"spin"
	age = 0.0
	swept = 0.0
	_limit(at, reach, 0.51)
	var blade := h.visual.blade_world()
	trail_angle = Hero.yaw_of(blade[1] - origin) if blade.size() > 1 else h.facing_yaw
	var left := h.visual.left_blade()
	left_angle = Hero.yaw_of(left[1] - origin) if left.size() > 1 else trail_angle + PI
	left_swept = 0.0

func land(at: Vector3, reach: float) -> void:
	twin = false
	mode = &"land"
	age = 0.0
	_limit(at, reach, 0.24)

func _dir(a: float) -> Vector3:
	return Vector3(-sin(a), 0, -cos(a))

func _clip(a: float) -> float:
	var j := floori(a * N / TAU)
	return minf(bounds[posmod(j, N)], bounds[posmod(j + 1, N)])

var _drawing := false

## The surface opens on its first vertex: ending an empty one is an engine error.
func _v(p: Vector3, c: Color, alpha: float) -> void:
	if not _drawing:
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		_drawing = true
	surface.surface_set_color(Color(c, clampf(alpha, 0.0, 1.0)))
	surface.surface_add_vertex(p)

func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, fade: float, edge: float) -> void:
	_v(a,col,fade)
	_v(b,col,edge)
	_v(c,col,fade)
	_v(c,col,fade)
	_v(b,col,edge)
	_v(d,col,edge)

func _spark(p: Vector3, velocity: Vector3, size: float, col: Color, alpha: float) -> void:
	var tip := p + velocity
	var side := velocity.normalized().cross(Vector3(0.42,0.62,0.66)).normalized() * size
	_v(p - side,col,alpha)
	_v(p + side,col,alpha)
	_v(tip,col,alpha * 0.12)

func _ring(r: float, width: float, col: Color, opacity: float) -> void:
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		if minf(_clip(a),_clip(b)) < r - 0.002: continue
		var p := origin + Vector3.UP * 0.034
		var inner := maxf(0.0,r-width)
		_strip(p+_dir(a)*inner,p+_dir(a)*r,p+_dir(b)*inner,p+_dir(b)*r,col,0.0,opacity)

func _charge() -> void:
	_gleam(h.visual.blade_world())
	if twin:
		_gleam(h.visual.left_blade())


func _gleam(blade: PackedVector3Array) -> void:
	if blade.size() < 2: return
	var k := smoothstep(0.0,0.18,age)
	var end: Vector3 = blade[0].lerp(blade[1], k)
	var offset := Vector3.UP * (0.009 + 0.025*k)
	_strip(blade[0]-offset,blade[0]+offset,end-offset,end+offset,_tint(GOLD),k*0.75,k)
	for i in 6:
		_spark(end,_dir(i*TAU/6)*k*0.10,0.012,_tint(IVORY),k)


func _spin() -> void:
	var fade := 1.0 - smoothstep(0.35,0.535,age)
	_ring(radius,0.027,_tint(GOLD),fade * 0.26)
	var right := h.visual.blade_world()
	if right.size() > 1 and age < 0.41:
		var next := Hero.yaw_of(right[1]-origin)
		swept = minf(PI, swept + absf(angle_difference(trail_angle,next)))
		trail_angle = next
	_wake(right, trail_angle, swept, fade)
	if not twin: return
	var left := h.visual.left_blade()
	if left.size() > 1 and age < 0.41:
		var next := Hero.yaw_of(left[1]-origin)
		left_swept = minf(PI, left_swept + absf(angle_difference(left_angle,next)))
		left_angle = next
	_wake(left, left_angle, left_swept, fade)


func _wake(blade: PackedVector3Array, lead: float, turned: float, fade: float) -> void:
	var y := 0.48
	if blade.size() > 1 and age < 0.41:
		y = clampf(blade[1].y - origin.y,0.28,0.69)
	var span := maxf(0.024, turned * fade)
	var root := 0.75 if blade.size() < 2 else clampf(CombatMath.flat(blade[1] - origin).length(),0.43,0.86)
	# Feather both sides of a white core. Two fine detached wind lines peel off the wake.
	for band in 5:
		var old_a := Vector3.ZERO
		var old_b := Vector3.ZERO
		var old_bound := 0.0
		for i in 65:
			var u := i / 64.0
			var a := lead - span * u - (0.22 if band > 2 else 0.0)
			var limit := _clip(a)
			var d := _dir(a)
			var taper := pow(1.0-u,0.72)
			var r := lerpf(root, radius * (0.952 - 0.10*u*u), 1.0-pow(1.0-minf(u*3.7,1.0),3.0))
			var w := 0.026 + 0.36 * taper * (0.34 + 0.66*smoothstep(0.0,0.18,u))
			var v := y - 0.15 * u + sin(u*PI)*0.062
			var lo := r - 1.71*w
			var hi := r
			var col := _tint(Color("f13e1f")).lerp(_tint(Color("ff871f")),taper)
			var power := 1.0
			var inside := 0.0
			match band:
				1:
					lo = r - 0.28*w
					hi = r + 0.024*w
					col = _tint(GOLD).lerp(_tint(IVORY),minf(1.0,taper*1.6))
					power = 1.0
					inside = 0.92
				2:
					lo = minf(radius,r + 0.41*w)
					hi = r
					col = _tint(Color("ff581b"))
					power = 0.95
				3,4:
					hi = r * (1.06 if band == 3 else 0.73)
					lo = hi - 0.034*taper
					v += (0.074 if band == 3 else -0.093) * sin(u*PI)
					col = _tint(IVORY)
					power = 0.83*sin(PI*u)
			var base := origin + Vector3.UP*v
			var inner := base + d * minf(lo,limit)
			var outer := base + d * minf(hi,limit)
			if i > 0 and absf(old_bound-limit) < 0.14 and limit > 0.18:
				_strip(old_a,old_b,inner,outer,col,inside*fade*taper,power*fade*sqrt(taper))
			old_a = inner
			old_b = outer
			old_bound = limit
	if turned < 0.18: return
	for i in 19:
		var u := fposmod(i*0.618 + age*1.7,1.0)
		var a := lead - u*span
		var d := _dir(a)
		var r := radius * (0.64 + 0.33*fposmod(i*0.414,1.0))
		if r + 0.045 > _clip(a): continue
		var p := origin + d*r + Vector3.UP*(y+0.21*sin(i*12.1 + age*6.0))
		_spark(p, d.cross(Vector3.UP)*(0.04 + 0.14*u)*fade + Vector3.UP*0.013,0.009,_tint(IVORY),fade*sin(u*PI))

func _land() -> void:
	if age == 0.0:
		var disc := h.visual.shield_disc()
		rim = disc[0] if not disc.is_empty() else origin
		rim.y = origin.y + 0.035
	var t := clampf(age/0.37,0.0,1.0)
	var r := 0.22 + (radius - 0.22) * (1.0 - pow(1.0-t,2.8))
	var fade := 1.0 - smoothstep(0.28,1.0,t)
	_ring(r,0.34,Color("ff741e"),0.83*fade)
	_ring(r,0.086,IVORY,fade)
	_ring(r*0.85,0.035,GOLD,fade*0.79)
	for i in 32:
		var a := TAU*i/32
		var d := _dir(a)
		var p := origin + d*r + Vector3.UP*0.04
		if r > 0.3 and r <= _clip(a):
			_spark(p,-d*(0.09+0.19*absf(sin(i*17.13))),0.029,GOLD,fade)
		if i % 2 == 0: continue
		var k := 0.5 + 0.5*sin(i*137.2)
		var v := d * (0.14 + k*0.23) + Vector3.UP*(0.08+k*0.24)
		var particle := rim + v*(0.2 + age*4.2) - Vector3.UP*age*age*5.0
		if particle.y >= 0.02 and CombatMath.flat(particle-origin).length() < _clip(Hero.yaw_of(particle-origin)):
			_spark(particle,v*0.51,0.022,IVORY,fade)
		if age < 0.105 and (rim+d*0.26-origin).length() < _clip(Hero.yaw_of(rim+d*0.26-origin)):
			_spark(rim,d*0.26 + Vector3.UP*0.047,0.047,IVORY,1.0-age/0.105)

## The Swordsman's Spin Sweep: silver-cyan, one wake per blade.
var twin := false
var left_angle := 0.0
var left_swept := 0.0
var strike_axis := Vector3.FORWARD
var second_age := -1.0

func cross_cut(at: Vector3, direction: Vector3, second: bool) -> void:
	twin = true
	if not second:
		mode = &"cross"
		age = 0.0
		second_age = -1.0
		strike_axis = direction
		_limit(at,1.42,0.51)
	else:
		second_age = age

func _cross_line(t: float, side: float) -> void:
	if t < 0 or t > 0.31: return
	var fade := 1.0-smoothstep(0.13,0.31,t)
	var width := strike_axis.cross(Vector3.UP)
	var old := Vector3.ZERO
	var old_clear := false
	for i in 49:
		var u := float(i)/48.0
		var x := (u*2.0-1.0)*side
		var ground := strike_axis*(0.87-0.31*x*side+0.12*sin(PI*u)) + width*x*0.84
		var reach := _clip(Hero.yaw_of(ground))
		var clear := ground.length() <= reach
		var p := origin + ground + Vector3.UP*(0.47+0.385*x*side)
		if old_clear and clear:
			var across := (p-old).normalized().cross(Vector3.UP).normalized()
			var w := across*(0.024+0.074*sin(u*PI))*fade
			_strip(old-w*1.82,old,p-w*1.82,p,Color("1384de"),0.0,fade)
			_strip(old+w*1.42,old,p+w*1.42,p,Hero.ICE,0.0,fade)
			_strip(old-w*0.32,old+w*0.32,p-w*0.32,p+w*0.32,Hero.SILVER,fade,fade)
		old = p
		old_clear = clear

func _physics_process(delta: float) -> void:
	_fit_pose(delta)
	if mode == &"": return
	surface.clear_surfaces()
	if (mode == &"cross" and age > 0.35) or (mode == &"charge" and h.state != Hero.State.CRESCENT) or (mode == &"land" and age > 0.37) or (mode == &"spin" and age > 0.535):
		mode = &""
		return
	if draw_effects:
		match mode:
			&"charge": _charge()
			&"spin": _spin()
			&"land": _land()
			&"cross":
				_cross_line(age,1.0)
				if second_age >= 0.0: _cross_line(age-second_age,-1.0)
		_bursts()
		if _drawing:  # a late frame can have nothing left to draw
			surface.surface_end()
			_drawing = false
	age += delta
