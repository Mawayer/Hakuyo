extends MeshInstance3D
## One translucent mesh for the two specials. World space, driven by the pose clock.
## The state moves on every physics tick (_physics_process); the mesh is built once per frame on
## screen at most (_process), because building it is what costs.
const N := 128
const GOLD := Color("ffc251")
const IVORY := Color("fffbd9")
const FIRE := Color("ff811c")
var surface := ArrayMesh.new()
var ink := StandardMaterial3D.new()
var bounds := PackedFloat32Array()
var mode := &""
var age := 0.0
var _spin_rate := 1.0  ## Blade Spiral's speed: its wake keeps up with the blades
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
	material_override = ink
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
	_since = BUILD_EVERY  # shown at once: game time all but stops in the hit-stop that follows

func _bursts() -> void:
	for j in hits.size():
		var t := (age - times[j]) / 0.17
		if t > 1.0: continue
		for i in 13:
			var d := (_dir(TAU*i/13) + Vector3.UP*(0.28 + sin(i*3.9))).normalized()
			var p := hits[j] + d*(0.055+t*(0.21+0.14*sin(i*4.23)))
			_spark(p, d*0.15*(1.0-t),0.021*(1.0-t),_tint(IVORY if i%3 else GOLD),1.0-t)

## An evade cut the cast short: the Spiral's ring (it follows the hero) goes, and so does a Roar that
## never shouted. A landed Shieldquake, a shouted Roar and the Flurry fade out by themselves.
func interrupt(from: int, released: bool) -> void:
	if from == Hero.State.CRESCENT or (from == Hero.State.ROAR and not released):
		mode = &""
		surface.clear_surfaces()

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


func release(at: Vector3, reach: float, rate := 1.0) -> void:
	_spin_rate = rate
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

## The ring of a landing: Shieldquake's gold, or the Duelist's leap in ice.
func land(at: Vector3, reach: float, duelist := false) -> void:
	twin = duelist
	mode = &"land"
	age = 0.0
	_limit(at, reach, 0.24)

func _dir(a: float) -> Vector3:
	return Vector3(-sin(a), 0, -cos(a))

func _clip(a: float) -> float:
	var j := floori(a * N / TAU)
	return minf(bounds[posmod(j, N)], bounds[posmod(j + 1, N)])

## The triangles of the mesh being built, uploaded in one call: a call into the engine for each vertex
## took most of the build. The buffers only grow; the first _n entries are this build's.
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _n := 0

func _room(more: int) -> void:
	if _n + more <= _points.size(): return
	var size := maxi(6144, _points.size() * 2)
	_points.resize(size)
	_colors.resize(size)

func _v(p: Vector3, c: Color, alpha: float) -> void:
	_room(1)
	c.a = clampf(alpha, 0.0, 1.0)
	_points[_n] = p
	_colors[_n] = c
	_n += 1

func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, fade: float, edge: float) -> void:
	_room(6)
	var n := _n
	_points[n] = a
	_points[n + 1] = b
	_points[n + 2] = c
	_points[n + 3] = c
	_points[n + 4] = b
	_points[n + 5] = d
	col.a = clampf(fade, 0.0, 1.0)
	_colors[n] = col
	_colors[n + 2] = col
	_colors[n + 3] = col
	col.a = clampf(edge, 0.0, 1.0)
	_colors[n + 1] = col
	_colors[n + 4] = col
	_colors[n + 5] = col
	_n = n + 6

func _spark(p: Vector3, velocity: Vector3, size: float, col: Color, alpha: float) -> void:
	var tip := p + velocity
	var side := velocity.normalized().cross(Vector3(0.42,0.62,0.66)).normalized() * size
	_v(p - side,col,alpha)
	_v(p + side,col,alpha)
	_v(tip,col,alpha * 0.12)

func _ring(r: float, width: float, col: Color, opacity: float, step := 1) -> void:
	for i in range(0, N, step):
		var a := TAU * i / N
		var b := TAU * (i + step) / N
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


## Follows both blades on every tick: a late frame must not lose part of a turn.
func _track_spin() -> void:
	_right = h.visual.blade_world()
	if _right.size() > 1 and age < 0.76:
		var next := Hero.yaw_of(_right[1]-origin)
		swept = minf(PI, swept + absf(angle_difference(trail_angle,next)))
		trail_angle = next
	if not twin: return
	_left = h.visual.left_blade()
	if _left.size() > 1 and age < 0.76:
		var next := Hero.yaw_of(_left[1]-origin)
		left_swept = minf(PI, left_swept + absf(angle_difference(left_angle,next)))
		left_angle = next


func _spin() -> void:
	var fade := 1.0 - smoothstep(0.70,0.885,age) # two turns
	_ring(radius,0.027,_tint(GOLD),fade * 0.26)
	_wake(_right, trail_angle, swept, fade)
	if twin:
		_wake(_left, left_angle, left_swept, fade)


## The wake's shape along its length, the same for every build: [taper, its root, the rise from the
## blade's root to the rim, the width, the bulge] at each of the WAKE_STEPS + 1 points.
const WAKE_STEPS := 64
static var _wake_shape: Array[PackedFloat64Array] = _shape_wake()

static func _shape_wake() -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = [[], [], [], [], []]
	for i in WAKE_STEPS + 1:
		var u := i / float(WAKE_STEPS)
		var taper := pow(1.0-u,0.72)
		out[0].append(taper)
		out[1].append(sqrt(taper))
		out[2].append(1.0-pow(1.0-minf(u*3.7,1.0),3.0))
		out[3].append(0.026 + 0.36 * taper * (0.34 + 0.66*smoothstep(0.0,0.18,u)))
		out[4].append(sin(u*PI))
	return out

func _wake(blade: PackedVector3Array, lead: float, turned: float, fade: float) -> void:
	var y := 0.48
	if blade.size() > 1 and age < 0.76:
		y = clampf(blade[1].y - origin.y,0.28,0.69)
	var span := maxf(0.024, turned * fade)
	var root := 0.75 if blade.size() < 2 else clampf(CombatMath.flat(blade[1] - origin).length(),0.43,0.86)
	var tapers := _wake_shape[0]
	var roots := _wake_shape[1]
	var rises := _wake_shape[2]
	var widths := _wake_shape[3]
	var bulges := _wake_shape[4]
	var tail := _tint(Color("f13e1f"))
	var head := _tint(Color("ff871f"))
	var gold := _tint(GOLD)
	var ivory := _tint(IVORY)
	var ember := _tint(Color("ff581b"))
	var dirs := PackedVector3Array()
	var limits := PackedFloat64Array()
	dirs.resize(WAKE_STEPS + 1)
	limits.resize(WAKE_STEPS + 1)
	# Feather both sides of a white core. Two fine detached wind lines peel off the wake.
	for band in 5:
		if band == 0 or band == 3:  # the wind lines trail the rest
			for i in WAKE_STEPS + 1:
				var a := lead - span * (i / float(WAKE_STEPS)) - (0.22 if band == 3 else 0.0)
				dirs[i] = _dir(a)
				limits[i] = _clip(a)
		var old_a := Vector3.ZERO
		var old_b := Vector3.ZERO
		var old_bound := 0.0
		for i in WAKE_STEPS + 1:
			var u := i / float(WAKE_STEPS)
			var limit := limits[i]
			var taper := tapers[i]
			var r := lerpf(root, radius * (0.952 - 0.10*u*u), rises[i])
			var w := widths[i]
			var v := y - 0.15 * u + bulges[i]*0.062
			var lo := r - 1.71*w
			var hi := r
			var col: Color
			var power := 1.0
			var inside := 0.0
			match band:
				0: col = tail.lerp(head,taper)
				1:
					lo = r - 0.28*w
					hi = r + 0.024*w
					col = gold.lerp(ivory,minf(1.0,taper*1.6))
					inside = 0.92
				2:
					lo = minf(radius,r + 0.41*w)
					hi = r
					col = ember
					power = 0.95
				_:
					hi = r * (1.06 if band == 3 else 0.73)
					lo = hi - 0.034*taper
					v += (0.074 if band == 3 else -0.093) * bulges[i]
					col = ivory
					power = 0.83*bulges[i]
			var base := origin + Vector3.UP*v
			var inner := base + dirs[i] * minf(lo,limit)
			var outer := base + dirs[i] * minf(hi,limit)
			if i > 0 and absf(old_bound-limit) < 0.14 and limit > 0.18:
				_strip(old_a,old_b,inner,outer,col,inside*fade*taper,power*fade*roots[i])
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

## Leaping Slash: both blades' sweep through the air, a broad sheet of ice behind each edge.
## It goes on fading under the landing ring.
const LEAP_WAKE := 0.24
var _wakes: Array = []  # [age, right blade, left blade], oldest first

func start_leap() -> void:
	twin = true
	mode = &"leap"
	age = 0.0
	hits.clear()
	times.clear()
	_wakes.clear()

## The blades' path keeps every tick, so the sheet stays smooth.
func _track_leap(delta: float, cutting: bool) -> void:
	for w: Array in _wakes: w[0] += delta
	while not _wakes.is_empty() and float(_wakes[0][0]) > LEAP_WAKE: _wakes.pop_front()
	if cutting: _wakes.append([0.0, h.visual.blade_world(), h.visual.left_blade()])

func _leap() -> void:
	for i in range(1, _wakes.size()):
		for side in [1, 2]:
			var a: PackedVector3Array = _wakes[i-1][side]
			var b: PackedVector3Array = _wakes[i][side]
			if a.size() < 2 or b.size() < 2: continue
			var fade := 1.0 - float(_wakes[i][0]) / LEAP_WAKE
			var a0 := a[0].lerp(a[1], 0.25)
			var b0 := b[0].lerp(b[1], 0.25)
			var a1 := a[0].lerp(a[1], 1.22)
			var b1 := b[0].lerp(b[1], 1.22)
			_strip(a0, a1, b0, b1, _tint(GOLD), fade * 0.12, fade * 0.72)
			_strip(a[0].lerp(a[1], 1.08), a1, b[0].lerp(b[1], 1.08), b1, _tint(IVORY), fade * 0.35, fade)

func _land() -> void:
	var t := clampf(age/0.37,0.0,1.0)
	var from := radius * 0.45 if twin else 0.22  # the hit-stop holds the leap's ring where it starts
	var r := from + (radius - from) * (1.0 - pow(1.0-t,2.8))
	var fade := 1.0 - smoothstep(0.28,1.0,t)
	var step := 2 if twin else 1  # the leap's ring is small enough for half the segments
	_ring(r,0.34,_tint(Color("ff741e")),0.83*fade,step)
	_ring(r,0.086,_tint(IVORY),fade,step)
	_ring(r*0.85,0.035,_tint(GOLD),fade*0.79,step)
	for i in 32:
		var a := TAU*i/32
		var d := _dir(a)
		var p := origin + d*r + Vector3.UP*0.04
		if r > 0.3 and r <= _clip(a):
			_spark(p,-d*(0.09+0.19*absf(sin(i*17.13))),0.029,_tint(GOLD),fade)
		if i % 2 == 0: continue
		var k := 0.5 + 0.5*sin(i*137.2)
		var v := d * (0.14 + k*0.23) + Vector3.UP*(0.08+k*0.24)
		var particle := rim + v*(0.2 + age*4.2) - Vector3.UP*age*age*5.0
		if particle.y >= 0.02 and CombatMath.flat(particle-origin).length() < _clip(Hero.yaw_of(particle-origin)):
			_spark(particle,v*0.51,0.022,_tint(IVORY),fade)
		if age < 0.105 and (rim+d*0.26-origin).length() < _clip(Hero.yaw_of(rim+d*0.26-origin)):
			_spark(rim,d*0.26 + Vector3.UP*0.047,0.047,_tint(IVORY),1.0-age/0.105)

## Shield Bash: a shock ring thrown off the shield's face, standing upright along the blow.
const BASH_LIFE := 0.36
func start_bash(direction: Vector3) -> void:
	twin = false
	mode = &"bash"
	age = 0.0
	hits.clear()
	times.clear()
	strike_axis = CombatMath.flat(direction).normalized()
	var disc := h.visual.shield_disc()
	origin = disc[0] if not disc.is_empty() else h.global_position + Vector3.UP * 0.5

func _bash() -> void:
	var u := age / 0.2
	if u > 1.0: return
	var fade := 1.0 - u
	_rim_ring(origin + strike_axis * (0.06 + 0.16 * u), strike_axis, lerpf(0.4, 0.8, 1.0 - fade * fade), lerpf(0.15, 0.04, u), GOLD, fade)
	_rim_ring(origin + strike_axis * (0.05 + 0.08 * u), strike_axis, lerpf(0.14, 0.46, u), 0.045, IVORY, fade)

## The counter is ready: the shield's rim glints, and a ring at the feet (the shield is hidden from
## behind) closes in as the window runs out.
func _ready_glint() -> void:
	var disc := h.visual.shield_disc()
	if disc.is_empty(): return
	var pulse := 0.8 + 0.2 * cos(age * 26.0)
	var left := h.bash_window_frac()
	var feet := h.global_position + Vector3.UP * 0.03
	_rim_ring(feet, Vector3.UP, lerpf(0.42, 0.72, left), 0.06, Color("6b2f0c"), pulse * 0.8)  # dark edge, to stand out on the sand
	_rim_ring(feet, Vector3.UP, lerpf(0.36, 0.66, left), 0.10, GOLD, pulse)
	_rim_ring(feet, Vector3.UP, lerpf(0.36, 0.66, left), 0.03, IVORY, pulse)
	var n: Vector3 = (disc[1] as Vector3).normalized()
	_rim_ring((disc[0] as Vector3) + n * 0.02, n, float(disc[2]) * 1.12, 0.055, GOLD, pulse)
	_rim_ring((disc[0] as Vector3) + n * 0.02, n, float(disc[2]) * 1.04, 0.022, IVORY, pulse)

## A ring of outer radius r around `axis`.
func _rim_ring(at: Vector3, axis: Vector3, r: float, width: float, col: Color, alpha: float) -> void:
	var t1 := axis.cross(Vector3.UP)
	if t1.length_squared() < 0.01: t1 = axis.cross(Vector3.RIGHT)
	t1 = t1.normalized()
	var t2 := axis.cross(t1).normalized()
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var d0 := t1 * cos(a) + t2 * sin(a)
		var d1 := t1 * cos(b) + t2 * sin(b)
		_strip(at + d0 * (r - width), at + d0 * r, at + d1 * (r - width), at + d1 * r, col, alpha * 0.25, alpha)

## The Duelist's Blade Spiral & Crystal Flurry: silver-cyan (kintsugi gold when awakened).
const FLURRY_CUT_FRAMES := [7.0, 12.0, 17.0, 22.0, 27.0, 32.0, 37.0, 42.0, 47.0, 51.0]
var twin := false
var left_angle := 0.0
var left_swept := 0.0
var strike_axis := Vector3.FORWARD
var flurry_start_frame := 0.0
## Clip speed of this cast: the slow Flurry's effects keep pace with its cuts.
var flurry_rate := 1.0
var flurry_cutoff_frame := -1.0
var flurry_hit_pos: Array[Vector3] = []
var flurry_hit_frame: Array[float] = []
var flurry_hit_crit: Array[bool] = []

func start_flurry(at: Vector3, direction: Vector3, entry_frame: float, rate := 1.0) -> void:
	twin = true
	mode = &"flurry"
	age = 0.0
	flurry_start_frame = entry_frame
	flurry_rate = rate
	flurry_cutoff_frame = -1.0
	strike_axis = CombatMath.flat(direction).normalized()
	if strike_axis == Vector3.ZERO:
		strike_axis = Vector3.FORWARD
	flurry_hit_pos.clear()
	flurry_hit_frame.clear()
	flurry_hit_crit.clear()
	_limit(at, 1.85, 0.50)

## The clip frame the effects are on.
func _flurry_frame() -> float:
	return Hero.flurry_frame(flurry_start_frame, age, flurry_rate)

func flurry_hit(p: Vector3, is_crit := false) -> void:
	if mode != &"flurry": return
	flurry_hit_pos.append(p)
	flurry_hit_frame.append(_flurry_frame())
	flurry_hit_crit.append(is_crit)
	_since = BUILD_EVERY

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
	var f := _flurry_frame()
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

## Guardian's Roar (Astra draft 11): Fallen Knight spirit echo + 6 m cool white-silver shockwave
## with light gold trim (leaving gold crit numbers distinct). Zero per-frame allocations.
const ROAR_WHITE := Color("e5f2ff")
const ROAR_SILVER := Color("d0e1f2")
const ROAR_STEEL := Color("687e95")
const ROAR_GOLD := Color("ffe8b1")
const ROAR_MOTE_SILVER := Color("b7d2f2")
const ROAR_MOTE_GOLD := Color("f7e1b0")
const ROAR_SHEEN_HI := Color("d5e9ff")
const ROAR_SHEEN_LO := Color("9fbfda")
const ROAR_OUTLINE := Color("9ab1c2")
const ROAR_CORE := Color("f4fbff")
const ROAR_HALO := Color("7496b4")
const ROAR_TRAIL := Color("809eb9")
const ROAR_TICK := Color("d7e2ec")
const ROAR_TRIM := Color("fbe5b2")
const ROAR_FLECK := Color("adc1d9")
const ROAR_BREATH := Color("e0efff")
var roar_radius := 6.0
## The effect below is timed around a shout on frame 13; the shout is now on Hero.ROAR_SHOUT_FRAME.
const ROAR_DELAY := Hero.ROAR_SHOUT_FRAME - 13.0
var roar_rate := 1.0

func start_roar(at: Vector3, direction: Vector3, reach := 6.0, rate := 1.0) -> void:
	roar_rate = rate
	twin = false
	mode = &"roar"
	age = 0.0
	origin = at
	roar_radius = reach
	radius = reach
	strike_axis = CombatMath.flat(direction).normalized()
	if strike_axis == Vector3.ZERO:
		strike_axis = Vector3.FORWARD
	hits.clear()
	times.clear()

func _roar_ring(r: float, width: float, col: Color, opacity: float, y := 0.032, segs := 64) -> void:
	if r <= 0.01 or opacity <= 0.005: return
	var inner := maxf(0.0, r - width)
	var p := origin + Vector3.UP * y
	for i in segs:
		var a := TAU * float(i) / float(segs)
		var b := TAU * float(i + 1) / float(segs)
		_strip(p + _dir(a) * inner, p + _dir(a) * r, p + _dir(b) * inner, p + _dir(b) * r, col, 0.0, opacity)

func _roar_band(r: float, half_w: float, col: Color, opacity: float, y := 0.032, segs := 64) -> void:
	if r <= 0.01 or opacity <= 0.005: return
	var lo := maxf(0.0, r - half_w)
	var hi := r + half_w
	var p := origin + Vector3.UP * y
	for i in segs:
		var a := TAU * float(i) / float(segs)
		var b := TAU * float(i + 1) / float(segs)
		_strip(p + _dir(a) * lo, p + _dir(a) * hi, p + _dir(b) * lo, p + _dir(b) * hi, col, opacity, opacity)

## The shockwave's standing edge: a low wall at the wave front, fading out upward.
func _roar_wall(r: float, height: float, fade: float, segs: int) -> void:
	if r <= 0.05 or fade <= 0.005: return
	var up := Vector3.UP * height * (0.45 + 0.55 * fade)
	for i in segs:
		var a := origin + _dir(TAU * float(i) / float(segs)) * r
		var b := origin + _dir(TAU * float(i + 1) / float(segs)) * r
		_strip(a, a + up, b, b + up, ROAR_CORE, fade * 0.6, 0.0)

## Up to the shout it keeps pace with the clip; from there the shockwave runs at its own speed.
func _roar_frame() -> float:
	var shout := Hero.ROAR_SHOUT_FRAME / (60.0 * roar_rate)
	return age * 60.0 * roar_rate - ROAR_DELAY if age < shout else 13.0 + (age - shout) * 60.0

func _roar() -> void:
	var f := _roar_frame()
	var low := Game.quality == Game.Quality.LOW
	var right := strike_axis.cross(Vector3.UP).normalized()
	# 1. Fallen Knight spirit echo behind Guardian (F7..F28, 21f)
	if f >= 7.0 and f <= 28.0:
		var rise_u := clampf((f - 7.0) / 7.0, 0.0, 1.0)
		var float_u := clampf((f - 17.0) / 11.0, 0.0, 1.0)
		var alpha: float
		if f < 13.0:
			alpha = 0.86 * clampf((f - 7.0) / 6.0, 0.0, 1.0)
		elif f <= 17.0:
			alpha = 0.86
		else:
			alpha = 0.86 * (1.0 - float_u)
		var shoulder_y := lerpf(1.06, 1.55, rise_u) + 0.13 * float_u
		var helm_y := shoulder_y + 0.54
		var pike_y := shoulder_y + 0.70
		var anchor := origin - strike_axis * 0.38
		# Torso / shoulders silhouette (cool white core + silver edges + steel lower shadow)
		var waist := anchor + Vector3.UP * (shoulder_y - 0.52)
		var sh_l := anchor - right * 0.52 + Vector3.UP * shoulder_y
		var sh_r := anchor + right * 0.52 + Vector3.UP * shoulder_y
		_strip(waist - right * 0.30, sh_l, waist + right * 0.30, sh_r, ROAR_WHITE, alpha * 0.45, alpha)
		_strip(sh_l - right * 0.08, sh_l, waist - right * 0.34, waist - right * 0.28, ROAR_SILVER, 0.0, alpha * 0.9)
		_strip(sh_r, sh_r + right * 0.08, waist + right * 0.28, waist + right * 0.34, ROAR_SILVER, alpha * 0.9, 0.0)
		# Winged helm & pale-gold crest (reaches 2.09 m)
		var neck := anchor + Vector3.UP * (shoulder_y + 0.08)
		var crown := anchor + Vector3.UP * helm_y
		_v(neck - right * 0.14, ROAR_SILVER, alpha * 0.9)
		_v(neck + right * 0.14, ROAR_SILVER, alpha * 0.9)
		_v(crown, ROAR_WHITE, alpha)
		# Helm wings + gold crest strip
		for s: float in [-1.0, 1.0]:
			_v(neck + right * (0.12 * s) + Vector3.UP * 0.16, ROAR_SILVER, alpha * 0.85)
			_v(neck + right * (0.38 * s) + Vector3.UP * 0.42, ROAR_WHITE, alpha * 0.95)
			_v(neck + right * (0.20 * s) + Vector3.UP * 0.36, ROAR_GOLD, alpha * 0.80)
		_strip(neck - right * 0.03 + Vector3.UP * 0.18, neck + right * 0.03 + Vector3.UP * 0.18,
				crown - right * 0.02, crown + right * 0.02, ROAR_GOLD, alpha * 0.9, alpha)
		# Raised spectral shield (0.65 m wide on left side, pale gold trim)
		var sh_c := anchor - right * 0.72 + Vector3.UP * (shoulder_y - 0.05) + strike_axis * 0.18
		var sh_w := 0.325
		var sh_h := 0.36
		_strip(sh_c - right * sh_w - Vector3.UP * sh_h * 0.6, sh_c - right * sh_w + Vector3.UP * sh_h,
				sh_c + right * sh_w - Vector3.UP * sh_h * 0.6, sh_c + right * sh_w + Vector3.UP * sh_h,
				ROAR_STEEL.lerp(ROAR_WHITE, 0.55), alpha * 0.55, alpha * 0.88)
		_strip(sh_c - right * (sh_w + 0.035) + Vector3.UP * (sh_h - 0.04), sh_c - right * (sh_w + 0.035) + Vector3.UP * sh_h,
				sh_c + right * (sh_w + 0.035) + Vector3.UP * (sh_h - 0.04), sh_c + right * (sh_w + 0.035) + Vector3.UP * sh_h,
				ROAR_GOLD, alpha * 0.85, alpha * 0.95)
		# Spectral pike shaft + pale-gold spear forks (reaches 2.25 m on right side)
		var pk_b := anchor + right * 0.64 + Vector3.UP * (shoulder_y - 0.70)
		var pk_t := anchor + right * 0.68 + Vector3.UP * pike_y
		_strip(pk_b - right * 0.028, pk_b + right * 0.028, pk_t - right * 0.018, pk_t + right * 0.018, ROAR_SILVER, alpha * 0.4, alpha)
		for s: float in [-1.0, 1.0]:
			_v(pk_t - Vector3.UP * 0.24, ROAR_GOLD, alpha * 0.9)
			_v(pk_t - Vector3.UP * 0.14 + right * (0.12 * s), ROAR_GOLD, alpha * 0.95)
			_v(pk_t - Vector3.UP * 0.02 + right * (0.04 * s), ROAR_WHITE, alpha)
		# 9 tapered lower pennants dissolving downward
		for i in 9:
			var frac := (float(i) / 8.0) * 2.0 - 1.0
			var top_p := anchor + right * (frac * 0.56) + Vector3.UP * (shoulder_y - 0.42) - strike_axis * (0.06 * absf(frac))
			var pen_len := 0.52 + 0.16 * cos(frac * PI * 0.5)
			var bot_p := top_p - Vector3.UP * pen_len - strike_axis * 0.08
			var pw := 0.055
			_v(top_p - right * pw, ROAR_STEEL, alpha * 0.72)
			_v(top_p + right * pw, ROAR_SILVER, alpha * 0.72)
			_v(bot_p, ROAR_STEEL, 0.0)
	# 2. 30 rising motes (F8..F26, 18f; 25 silver + 5 pale gold; 12 on Low)
	if f >= 8.0 and f <= 26.0:
		var u := clampf((f - 8.0) / 18.0, 0.0, 1.0)
		var fade := 1.0 - smoothstep(11.0 / 18.0, 1.0, u)
		var count := 12 if low else 30
		for i in count:
			var ang := TAU * float(i) / float(count) + 0.35
			var rad := 0.48 + 0.46 * fposmod(float(i) * 0.618, 1.0)
			var y_m := lerpf(0.15, 1.90, clampf(u * (0.75 + 0.45 * fposmod(float(i) * 0.414, 1.0)), 0.0, 1.0))
			var p := origin - strike_axis * 0.25 + _dir(ang) * rad + Vector3.UP * y_m
			var is_gold := (i % 6) == 0
			_spark(p, Vector3.UP * 0.055, 0.008, ROAR_MOTE_GOLD if is_gold else ROAR_MOTE_SILVER, fade * 0.88)
	# 3. Shield rim and upper 23% pike sheen (F10..F20, 10f, peak F13)
	if f >= 10.0 and f <= 20.0:
		var sheen_a := (f - 10.0) / 3.0 if f < 13.0 else 1.0 - (f - 13.0) / 7.0
		sheen_a = clampf(sheen_a, 0.0, 1.0)
		var disc := h.visual.shield_disc()
		if not disc.is_empty():
			var sc: Vector3 = disc[0]
			var sn: Vector3 = (disc[1] as Vector3).normalized()
			var t1 := sn.cross(Vector3.UP)
			if t1.length_squared() < 0.01: t1 = sn.cross(Vector3.RIGHT)
			t1 = t1.normalized()
			var t2 := sn.cross(t1).normalized()
			for i in 16:
				var a0 := TAU * float(i) / 16.0
				var a1 := TAU * float(i + 1) / 16.0
				var d0 := t1 * cos(a0) + t2 * sin(a0)
				var d1 := t1 * cos(a1) + t2 * sin(a1)
				_strip(sc + d0 * 0.158, sc + d0 * 0.170, sc + d1 * 0.158, sc + d1 * 0.170, ROAR_SHEEN_HI, sheen_a * 0.6, sheen_a)
		var blade := h.visual.blade_world()
		if blade.size() > 1:
			var hi_start := blade[0].lerp(blade[1], 0.77)
			var side_b := (blade[1] - blade[0]).normalized().cross(strike_axis)
			if side_b.length_squared() < 0.01: side_b = right
			side_b = side_b.normalized() * 0.008
			_strip(hi_start - side_b, hi_start + side_b, blade[1] - side_b, blade[1] + side_b, ROAR_SHEEN_LO.lerp(ROAR_SHEEN_HI, sheen_a), sheen_a * 0.7, sheen_a)
	# 4. Full-radius 6.0 m outline (F13..F32, 19f, fade F23..F32)
	if f >= 13.0 and f <= 32.0:
		var out_a := 0.72 if f <= 23.0 else 0.72 * (1.0 - (f - 23.0) / 9.0)
		_roar_band(roar_radius, 0.007, ROAR_OUTLINE, out_a, 0.032, 48 if low else 72)
	# 5. Expanding 6.0 m shockwave + 12 pale-gold arcs + 12 silver radial ticks (F13..F32)
	if f >= 13.0 and f <= 32.0:
		var u := clampf((f - 13.0) / 10.0, 0.0, 1.0)
		var r := roar_radius * (1.0 - pow(1.0 - u, 1.4))
		var fade := 1.0 if f <= 23.0 else 1.0 - (f - 23.0) / 9.0
		var segs := 48 if low else 72
		_roar_ring(r + 0.12, 0.62, ROAR_HALO, fade * 0.75, 0.034, segs)
		_roar_band(r, 0.075, ROAR_CORE, fade * 0.95, 0.036, segs)
		if r > 0.4:
			_roar_band(r - 0.36, 0.035, ROAR_TRAIL, fade * 0.72, 0.033, segs)
		_roar_wall(r, 0.55, fade, segs)
		# 12 short pale-gold arcs just inside the crest + 12 silver radial ticks (0.25 m)
		if r > 0.22:
			var r_gold := maxf(0.05, r - 0.07)
			var p_g := origin + Vector3.UP * 0.037
			for i in 12:
				var ca := TAU * float(i) / 12.0
				var a0 := ca - 0.075
				var a1 := ca + 0.075
				_strip(p_g + _dir(a0) * (r_gold - 0.022), p_g + _dir(a0) * r_gold,
						p_g + _dir(a1) * (r_gold - 0.022), p_g + _dir(a1) * r_gold, ROAR_TRIM, fade * 0.7, fade * 0.92)
				var ta := ca + TAU / 24.0
				var td := _dir(ta)
				var tw := td.cross(Vector3.UP) * 0.009
				var ti := p_g + td * maxf(0.0, r - 0.25)
				var to := p_g + td * r
				_strip(ti - tw, ti + tw, to - tw, to + tw, ROAR_TICK, 0.0, fade * 0.88)
		# 6. 45 silver flecks at wave front (15 on Low)
		var fcount := 15 if low else 45
		for i in fcount:
			var ang := TAU * float(i) / float(fcount) + sin(float(i) * 3.7) * 0.08
			var fd := _dir(ang)
			var fr := maxf(0.05, r - 0.50 * fposmod(float(i) * 0.618, 1.0))
			var fy := 0.04 + 0.18 * fposmod(float(i) * 0.414 + u * 0.5, 1.0)
			_spark(origin + fd * fr + Vector3.UP * fy, fd * 0.09 * fade, 0.010, ROAR_FLECK, fade * 0.85)
	# 7. Two pairs of breath arcs at chest height 0.83 m (F13..F20 and F16..F23)
	for pair_start: float in [13.0, 16.0]:
		if f >= pair_start and f <= pair_start + 7.0:
			var bu := (f - pair_start) / 7.0
			var bfade := 1.0 - bu
			var spread := lerpf(0.21, 0.95, bu)
			var bw := lerpf(0.014, 0.005, bu)
			for side: float in [-1.0, 1.0]:
				var old := Vector3.ZERO
				for s in 9:
					var su := float(s) / 8.0
					var ang_b := deg_to_rad(lerpf(-42.0, 42.0, su))
					var pt := origin + strike_axis * (0.28 + 0.24 * cos(ang_b)) + right * (side * (spread + 0.14 * sin(su * PI))) + Vector3.UP * (0.83 + 0.18 * sin(ang_b))
					if s > 0:
						var wv := Vector3.UP * bw
						_strip(old - wv, old + wv, pt - wv, pt + wv, ROAR_BREATH, bfade * 0.85, bfade * 0.85)
					old = pt

## Game time since the mesh was last built, and the age of the state it has to show.
const BUILD_EVERY := 1.0 / 60.0 - 0.001
var _since := 0.0
var _shown_age := 0.0
var _stale := false
var _right := PackedVector3Array()
var _left := PackedVector3Array()
## Meshes built so far, for the checks.
var builds := 0

func _physics_process(delta: float) -> void:
	_fit_pose(delta)
	if mode == &"" and h.bash_ready():
		mode = &"ready"
		age = 0.0
		hits.clear()
		times.clear()
	if mode == &"": return
	if _over():
		mode = &""
		surface.clear_surfaces()
		return
	match mode:
		&"spin": _track_spin()
		&"leap": _track_leap(delta, true)
		&"land":
			if age == 0.0:
				var disc := [] if twin else h.visual.shield_disc()
				rim = disc[0] if not disc.is_empty() else origin
				rim.y = origin.y + 0.035
			if twin: _track_leap(delta, false)
	_since = BUILD_EVERY if age == 0.0 else _since + delta  # a new effect shows at once
	_shown_age = age
	_stale = true
	age += delta * (_spin_rate if mode == &"spin" else 1.0)

func _over() -> bool:
	match mode:
		&"flurry":
			var f := _flurry_frame()
			if flurry_cutoff_frame < 0.0 and h.state != Hero.State.CROSS:
				flurry_cutoff_frame = f
			return f > 74.0 or (flurry_cutoff_frame >= 0.0 and f > flurry_cutoff_frame + 18.0)
		&"roar": return _roar_frame() > 33.0
		&"charge": return h.state != Hero.State.CRESCENT
		&"land": return age > 0.37
		&"spin": return age > 0.885
		&"leap": return h.state != Hero.State.LEAP
		&"bash": return age > BASH_LIFE
		&"ready": return not h.bash_ready()
	return false

## Three small sparks of its material at `at` until surface is cleared, for the loading card (Hero.warm_effects).
func show_once(at: Vector3) -> void:
	_n = 0
	for i in 3:
		_spark(at, _dir(i * TAU / 3) * 0.2, 0.05, GOLD, 1.0)
	_upload()


## Runs once after all of a late frame's ticks. Building on the ticks themselves (up to 8 in one frame,
## all but the last never seen) made a late frame later still.
func _process(_delta: float) -> void:
	if not _stale or mode == &"" or _since < BUILD_EVERY: return
	_build()

func _build() -> void:
	_since = clampf(_since - 1.0 / 60.0, 0.0, 1.0 / 120.0)  # the rest counts: an even 60 a second on any display
	_stale = false
	builds += 1
	surface.clear_surfaces()
	_n = 0
	if not draw_effects: return
	var next_age := age
	age = _shown_age  # the tick on screen, not the coming one
	match mode:
		&"charge": _charge()
		&"spin": _spin()
		&"land":
			_land()
			if twin: _leap()
		&"flurry": _flurry()
		&"roar": _roar()
		&"bash": _bash()
		&"leap": _leap()
		&"ready": _ready_glint()
	_bursts()
	_upload()
	age = next_age


func _upload() -> void:
	if _n > 0:  # a late frame can have nothing left to draw, and an empty surface is an engine error
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points.slice(0, _n)
		arrays[Mesh.ARRAY_COLOR] = _colors.slice(0, _n)
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
