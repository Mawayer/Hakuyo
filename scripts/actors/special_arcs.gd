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

## The Duelist's Blade Spiral & Crystal Flurry: silver-cyan (kintsugi gold when awakened).
const FLURRY_CUT_FRAMES := [7.0, 12.0, 17.0, 22.0, 27.0, 32.0, 37.0, 42.0, 47.0, 51.0]
var twin := false
var left_angle := 0.0
var left_swept := 0.0
var strike_axis := Vector3.FORWARD
var flurry_start_frame := 0.0
var flurry_cutoff_frame := -1.0
var flurry_hit_pos: Array[Vector3] = []
var flurry_hit_frame: Array[float] = []
var flurry_hit_crit: Array[bool] = []

func start_flurry(at: Vector3, direction: Vector3, entry_frame: float) -> void:
	twin = true
	mode = &"flurry"
	age = 0.0
	flurry_start_frame = entry_frame
	flurry_cutoff_frame = -1.0
	strike_axis = CombatMath.flat(direction).normalized()
	if strike_axis == Vector3.ZERO:
		strike_axis = Vector3.FORWARD
	flurry_hit_pos.clear()
	flurry_hit_frame.clear()
	flurry_hit_crit.clear()
	_limit(at, 1.85, 0.50)

func flurry_hit(p: Vector3, is_crit := false) -> void:
	if mode != &"flurry": return
	flurry_hit_pos.append(p)
	flurry_hit_frame.append(flurry_start_frame + age * 60.0)
	flurry_hit_crit.append(is_crit)

## Faceted crystal shard diamond along `dir` with a bright silver centre seam.
func _shard(base: Vector3, dir: Vector3, side: Vector3, length: float, half_w: float,
		body: Color, seam: Color, alpha: float) -> void:
	if length <= 0.01 or alpha <= 0.005: return
	var tip := base + dir * length
	var mid := base + dir * (length * 0.36)
	var up := Vector3.UP * (half_w * 0.45)
	var l_pt := mid - side * half_w
	var r_pt := mid + side * half_w
	var ridge := mid + up
	var a_tail := alpha * 0.35
	# left facet (base -> left -> tip)
	_v(base, body, a_tail); _v(l_pt, body, alpha * 0.82); _v(ridge, seam, alpha * 0.92)
	_v(ridge, seam, alpha * 0.92); _v(l_pt, body, alpha * 0.82); _v(tip, seam, alpha)
	# right facet (base -> ridge -> right -> tip)
	_v(base, body, a_tail); _v(ridge, seam, alpha * 0.92); _v(r_pt, body, alpha * 0.72)
	_v(ridge, seam, alpha * 0.92); _v(tip, seam, alpha); _v(r_pt, body, alpha * 0.72)
	# bright centre seam
	var sw := side * (half_w * 0.22)
	_strip(base - sw, base + sw, ridge - sw * 0.8, ridge + sw * 0.8, seam, alpha * 0.65, alpha)
	_v(ridge - sw * 0.8, seam, alpha); _v(ridge + sw * 0.8, seam, alpha); _v(tip, seam, alpha)

func _flurry() -> void:
	var f := flurry_start_frame + age * 60.0
	var lim := flurry_cutoff_frame if flurry_cutoff_frame >= 0.0 else 999.0
	var low := Game.quality == Game.Quality.LOW
	var base_yaw := Hero.yaw_of(strike_axis)
	var right := strike_axis.cross(Vector3.UP).normalized()
	var col_ice := _tint(GOLD)
	var col_silver := _tint(IVORY)
	var col_deep := _tint(FIRE)
	# 1. Gathering particles (F2..F12, skipped on fast entry F5)
	if flurry_start_frame < 4.0 and f >= 2.0 and f <= 12.0 and lim >= 2.0:
		var u := clampf((f - 2.0) / 10.0, 0.0, 1.0)
		var centre := origin + strike_axis * 0.14 + Vector3.UP * 0.54
		for i in 9:
			var ang := TAU * float(i) / 9.0 + u * 0.85
			var rad := lerpf(0.56, 0.07, u)
			var off := _dir(ang) * rad + Vector3.UP * (0.20 * sin(float(i) * 2.3) * (1.0 - u))
			var p := centre + off
			var inward := -off.normalized() * (0.14 * (1.0 - u * 0.55))
			_spark(p, inward, 0.017 * (1.0 - u * 0.35), col_silver if i % 2 == 0 else col_ice, sin(u * PI) * 0.92)
	# 2. Rapid slash streaks + 3 flecks per cut (F7..F51, 4 frames each)
	for idx in FLURRY_CUT_FRAMES.size():
		var cf := float(FLURRY_CUT_FRAMES[idx])
		if cf > lim or f < cf or f > cf + 4.0:
			continue
		var u := (f - cf) / 4.0
		var fade := 1.0 - u
		var side := 1.0 if idx % 2 == 0 else -1.0
		var tilt := 0.24 * side * (1.0 if idx % 4 < 2 else -0.65)
		var y_mid := 0.44 + 0.10 * fposmod(float(idx) * 0.618, 1.0) + (0.04 if side > 0.0 else -0.02)
		var dist := 0.92 + 0.14 * sin(float(idx) * 1.9)
		var p_dir := strike_axis
		var span := 0.46
		for line in 2:
			var d_off := dist + (0.0 if line == 0 else 0.14)
			var w_scale := 1.0 if line == 0 else 0.58
			var y0 := y_mid - tilt * 0.55 + (0.0 if line == 0 else 0.07 * side)
			var y1 := y_mid + tilt * 0.55 + (0.0 if line == 0 else 0.07 * side)
			var a_ground := p_dir * (d_off - 0.16) - right * (span * side)
			var b_ground := p_dir * (d_off + 0.10) + right * (span * side)
			var a_r := _clip(Hero.yaw_of(a_ground))
			var b_r := _clip(Hero.yaw_of(b_ground))
			if a_ground.length() > a_r:
				a_ground = a_ground.normalized() * a_r
			if b_ground.length() > b_r:
				b_ground = b_ground.normalized() * b_r
			var pa := origin + a_ground + Vector3.UP * y0
			var pb := origin + b_ground + Vector3.UP * y1
			var seg := pb - pa
			if seg.length() > 0.05:
				var across := seg.normalized().cross(Vector3.UP).normalized()
				var hw := (0.022 + 0.024 * fade) * w_scale
				_strip(pa - across * hw * 2.1, pa, pb - across * hw * 2.1, pb, col_ice, 0.0, fade * 0.78)
				_strip(pa + across * hw * 1.6, pa, pb + across * hw * 1.6, pb, col_deep, 0.0, fade * 0.62)
				_strip(pa - across * hw * 0.42, pa + across * hw * 0.42, pb - across * hw * 0.42, pb + across * hw * 0.42, col_silver, fade * 0.95, fade * 0.95)
		# 3 small flecks per cut
		for k in 3:
			var fk := float(k)
			var yaw_f := base_yaw + deg_to_rad(side * (-26.0 + 26.0 * fk) + sin(float(idx) * 3.1 + fk) * 8.0)
			var fd := _dir(yaw_f)
			var fr := minf(0.75 + 0.42 * u + 0.12 * fk, _clip(yaw_f))
			var fp := origin + fd * fr + Vector3.UP * (y_mid + 0.06 * (fk - 1.0))
			_spark(fp, (fd * 0.14 + right * (side * 0.08) + Vector3.UP * 0.03) * fade, 0.015 * fade, col_silver if k == 1 else col_ice, fade * 0.9)
	# 3. Dim cyan afterimages / echoes (F27..F51, cuts 4..9; skipped on Low)
	if not low:
		for idx in range(4, FLURRY_CUT_FRAMES.size()):
			var cf := float(FLURRY_CUT_FRAMES[idx])
			if cf > lim or f < cf or f > cf + 4.0:
				continue
			var u := (f - cf) / 4.0
			var alpha := 0.34 * (1.0 - u)
			var side := 1.0 if idx % 2 == 0 else -1.0
			var y_echo := 0.46 + 0.07 * sin(float(idx) * 2.1)
			var old_a := Vector3.ZERO
			var old_b := Vector3.ZERO
			var old_ok := false
			for s in 11:
				var su := float(s) / 10.0
				var yaw_e := base_yaw + deg_to_rad(side * lerpf(-44.0, 44.0, su))
				var lim_r := _clip(yaw_e)
				var ed := _dir(yaw_e)
				var r_out := minf(0.98 + 0.16 * sin(su * PI), lim_r)
				var r_in := minf(0.62, r_out)
				var ok := lim_r > 0.25 and r_out > r_in + 0.03
				var cur_a := origin + ed * r_in + Vector3.UP * (y_echo - 0.04 * sin(su * PI))
				var cur_b := origin + ed * r_out + Vector3.UP * (y_echo + 0.08 * sin(su * PI))
				if old_ok and ok:
					var w_fade := sin(su * PI) * alpha
					_strip(old_a, old_b, cur_a, cur_b, col_ice, 0.0, w_fade)
				old_a = cur_a
				old_b = cur_b
				old_ok = ok
	# 4. 7 gathering shards (F47..F56)
	if f >= 47.0 and f <= 56.0 and lim >= 47.0:
		var u := clampf((f - 47.0) / 9.0, 0.0, 1.0)
		var alpha := lerpf(0.32, 0.92, u)
		for i in 7:
			var frac := (float(i) / 6.0) * 2.0 - 1.0
			var yaw_g := base_yaw + deg_to_rad(frac * lerpf(50.0, 32.0, u))
			var gd := _dir(yaw_g)
			var r_g := minf(lerpf(0.72, 0.28, u), _clip(yaw_g))
			var y_g := 0.44 + 0.18 * absf(frac) * (1.0 - 0.5 * u) + 0.05 * sin(float(i) * 2.7 + u * 4.0)
			var base_p := origin + gd * r_g + Vector3.UP * y_g
			var side_v := gd.cross(Vector3.UP).normalized()
			_shard(base_p, gd, side_v, lerpf(0.14, 0.23, u), 0.032, col_ice, col_silver, alpha)
	# 5. Contact flash (F56..F59, 3 frames)
	if f >= 56.0 and f <= 59.0 and lim >= 56.0:
		var fade := 1.0 - (f - 56.0) / 3.0
		var r_c := minf(0.42, _clip(base_yaw))
		var cp := origin + strike_axis * r_c + Vector3.UP * 0.52
		for i in 8:
			var ang := TAU * float(i) / 8.0 + 0.2
			var ray_dir := (right * cos(ang) + Vector3.UP * sin(ang) * 0.85 + strike_axis * 0.25).normalized()
			var ray_len := (0.34 if i % 2 == 0 else 0.22) * (0.65 + 0.35 * fade)
			_spark(cp, ray_dir * ray_len, 0.036 * fade, col_silver, fade)
	# 6. Crystal fan: 9 faceted outward crystal shards with silver seams (F56..F72, 16 frames)
	if f >= 56.0 and f <= 72.0 and lim >= 56.0:
		var u := clampf((f - 56.0) / 16.0, 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - u, 2.4)
		var fade := 1.0 - smoothstep(0.42, 1.0, u)
		for i in 9:
			var frac := (float(i) / 8.0) * 2.0 - 1.0
			var yaw_s := base_yaw + deg_to_rad(frac * 45.0)
			var sd := _dir(yaw_s)
			var lim_r := _clip(yaw_s)
			var reach_scale := 1.0 + 0.10 * cos(frac * PI * 0.5)
			var tip_r := minf(lerpf(0.60, 1.40 * reach_scale, ease_out), lim_r)
			var base_r := minf(lerpf(0.24, 0.62, ease_out), maxf(0.0, tip_r - 0.04))
			var shard_len := tip_r - base_r
			if shard_len > 0.04:
				var y_s := 0.48 + 0.04 * cos(frac * PI * 0.5) - 0.03 * u
				var base_p := origin + sd * base_r + Vector3.UP * y_s
				var side_v := sd.cross(Vector3.UP).normalized()
				var hw := (0.068 if i == 4 else 0.056) * (1.0 - 0.28 * u)
				_shard(base_p, sd, side_v, shard_len, hw, col_ice, col_silver, fade * 0.96)
		# Subtle ground cone sheen so the wider frontal fan reads clearly from isometric view
		var arc_r := lerpf(0.55, 1.45, ease_out)
		var old_a := Vector3.ZERO
		var old_b := Vector3.ZERO
		var old_ok := false
		for s in 19:
			var su := float(s) / 18.0
			var yaw_a := base_yaw + deg_to_rad(lerpf(-56.0, 56.0, su))
			var lim_r := _clip(yaw_a)
			var ad := _dir(yaw_a)
			var ro := minf(arc_r, lim_r)
			var ri := maxf(0.0, ro - 0.24)
			var ok := lim_r > 0.22 and ro > ri + 0.02
			var ca := origin + ad * ri + Vector3.UP * 0.04
			var cb := origin + ad * ro + Vector3.UP * 0.04
			if old_ok and ok:
				_strip(old_a, old_b, ca, cb, col_ice, 0.0, fade * 0.42 * sin(su * PI))
			old_a = ca
			old_b = cb
			old_ok = ok
	# 7. 13 small splinters (F56..F70, 14 frames; skipped on Low)
	if not low and f >= 56.0 and f <= 70.0 and lim >= 56.0:
		var u := clampf((f - 56.0) / 14.0, 0.0, 1.0)
		var fade := 1.0 - u
		for i in 13:
			var frac := (float(i) / 12.0) * 2.0 - 1.0
			var yaw_p := base_yaw + deg_to_rad(frac * 52.0 + sin(float(i) * 5.7) * 4.5)
			var pd := _dir(yaw_p)
			var spd := 0.95 + 0.48 * fposmod(float(i) * 0.618, 1.0)
			var r_p := 0.40 + spd * u
			if r_p > _clip(yaw_p):
				continue
			var y_p := 0.46 + (0.20 + 0.14 * sin(float(i) * 3.9)) * u - 0.32 * u * u
			if y_p < 0.04:
				continue
			var pp := origin + pd * r_p + Vector3.UP * y_p
			_spark(pp, (pd * 0.16 + Vector3.UP * (0.04 - 0.08 * u)) * fade, 0.018 * fade,
					col_silver if i % 3 == 0 else col_ice, fade * 0.88)
	# 8. Target contact flecks from rapid hits
	for j in flurry_hit_pos.size():
		var dt_f := f - flurry_hit_frame[j]
		if dt_f < 0.0 or dt_f > 4.5:
			continue
		var fade := 1.0 - dt_f / 4.5
		var col := GOLD if flurry_hit_crit[j] else col_silver
		for k in 3:
			var ang := TAU * float(k) / 3.0 + float(j) * 1.1
			var d := (_dir(ang) + Vector3.UP * (0.25 + 0.3 * sin(float(j + k) * 2.9))).normalized()
			var p := flurry_hit_pos[j] + d * (0.04 + 0.18 * (1.0 - fade))
			_spark(p, d * (0.12 * fade), 0.018 * fade, col, fade)

func _physics_process(delta: float) -> void:
	_fit_pose(delta)
	if mode == &"": return
	surface.clear_surfaces()
	if mode == &"flurry":
		var f := flurry_start_frame + age * 60.0
		if flurry_cutoff_frame < 0.0 and h.state != Hero.State.CROSS:
			flurry_cutoff_frame = f
		if f > 74.0 or (flurry_cutoff_frame >= 0.0 and f > flurry_cutoff_frame + 18.0):
			mode = &""
			return
	elif (mode == &"charge" and h.state != Hero.State.CRESCENT) or (mode == &"land" and age > 0.37) or (mode == &"spin" and age > 0.535):
		mode = &""
		return
	if draw_effects:
		match mode:
			&"charge": _charge()
			&"spin": _spin()
			&"land": _land()
			&"flurry": _flurry()
		_bursts()
		if _drawing:  # a late frame can have nothing left to draw
			surface.surface_end()
			_drawing = false
	age += delta
