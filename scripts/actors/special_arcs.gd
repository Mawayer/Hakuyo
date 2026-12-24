extends EffectBrush
## The hero's skill effects (Astra pack 20): one mesh, one draw call, in world space, driven by the pose clock.
## The state moves on every physics tick (_physics_process); the mesh is built once per frame on
## screen at most (_process), because building it is what costs. Hit sparks, dust and the flash of light on the
## floor are Fx.hits; what stays on the ground is `mark`.
const GOLD := Color("ffc251")
const IVORY := Color("fffbd9")
## Pack 20's colours: a body, a deeper second one and a bright edge for each class.
const GUARDIAN_INKS := [Color("ffd175"), Color("ffa53a"), Color("fff2be")]
const DUELIST_INKS := [Color("63edff"), Color("3895ff"), Color("e4f7ff")]
const AMBER := Color(1.0, 0.33, 0.04)  # the shader shows colours lighter: on screen this is the pack's ffa03b

var bounds := PackedFloat32Array()
var mode := &""
var age := 0.0
var _spin_rate := 1.0  ## Blade Spiral's speed: its wake keeps up with the blades
var origin := Vector3.ZERO
var radius := 1.0
var rim := Vector3.ZERO
var trail_angle := 0.0
var swept := 0.0
var twin := false
var left_angle := 0.0
var left_swept := 0.0
var strike_axis := Vector3.FORWARD
var mark := GroundMark.new()
var buckler := ConvexPolygonShape3D.new()
var contact := PhysicsShapeQueryParameters3D.new()
var tuck := Vector3.ZERO
var h: Hero
## Where the base Shieldquake hit, and when: [place, age]. See burst.
var _bursts: Array = []
var _main := GOLD
var _deep := AMBER
var _edge := IVORY

func _ready() -> void:
	h = get_parent() as Hero
	process_physics_priority = 80
	global_transform = Transform3D.IDENTITY
	paint.shader = preload("res://shaders/skill_paint.gdshader")
	paint.render_priority = 19
	add_child(mark)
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

## An evade cut the cast short: the Spiral's ring (it follows the hero) goes, and so does a Roar that
## never shouted. A landed Shieldquake, a shouted Roar and the Flurry fade out by themselves.
func interrupt(from: int, released: bool) -> void:
	if from == Hero.State.CRESCENT or (from == Hero.State.ROAR and not released):
		mode = &""
		surface.clear_surfaces()

## Takes everything away at once (a new class, a new life).
func clear() -> void:
	mode = &""
	_cut = &""
	_wakes.clear()
	_bursts.clear()
	surface.clear_surfaces()
	mark.clear()
	tuck = Vector3.ZERO

func _begin_mode(next: StringName) -> void:
	mode = next
	age = 0.0
	twin = h.role == Hero.Role.SWORDSMAN
	_wakes.clear()
	_bursts.clear()

func wind_up() -> void:
	_begin_mode(&"charge")

func _limit(at: Vector3, reach: float, height: float) -> void:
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

## The colours of this effect: the Guardian's gold, the Duelist's ice, or gold again once his weapon is awakened.
func _choose_inks() -> void:
	var inks: Array = DUELIST_INKS if twin and not h.weapon_awakened else GUARDIAN_INKS
	_main = inks[0]
	_deep = inks[1]
	_edge = inks[2]

func _dir(a: float) -> Vector3:
	return Vector3(-sin(a), 0, -cos(a))

## How far an effect may reach at angle a before the wall there.
func _clip(a: float) -> float:
	var j := floori(a * N / TAU)
	return minf(bounds[posmod(j, N)], bounds[posmod(j + 1, N)])

func _clip_to(d: Vector3) -> float:
	return _clip(Hero.yaw_of(d))

# ================================================================ single strokes
## A glint on top of whatever plays: &"thrust" along the pike, &"pierce" the same with the charge's chevrons,
## &"cross" the X that closes the Duelist's combo.
const CUT_LIFE := {&"thrust": 0.12, &"pierce": 0.15, &"cross": 0.14}
## A stroke is drawn this much nearer the lens: its tip is inside the body it hits.
const NEARER := 0.45
var _cut := &""
var _cut_age := 0.0

func start_cut(what: StringName) -> void:
	_cut = what
	_cut_age = 0.0
	_fresh = true

func _stroke() -> void:
	var left := 1.0 - _cut_age / float(CUT_LIFE[_cut])
	if left <= 0.0: return
	var ahead := h.forward()
	if _cut == &"cross":
		var mid := h.global_position + ahead * 0.95 + Vector3.UP * 0.6 + NEARER * cam_z
		for s: float in [1.0, -1.0]:
			var arm := cam_x * 0.88 + cam_y * 0.62 * s
			var ink := _main if s > 0.0 else _deep
			for half: float in [-1.0, 1.0]:
				streak(mid, mid + arm * half, 0.14, Color(ink, 0.9 * left), 0.0, 0.35)
				streak(mid, mid + arm * half * 0.94, 0.045, Color(_edge, left), 0.0)
		star(mid, 0.3 * left, _main, left)
		return
	var pike := h.visual.blade_world()
	if pike.size() < 2: return
	var tip := pike[1] + NEARER * cam_z
	var line := (pike[1] - pike[0]).normalized()
	var root := tip - line * 0.62
	var side := line.cross(cam_z).normalized()
	streak(tip + line * 0.16, root, 0.1, Color(_main, 0.5 * left), 0.01, 0.05)
	streak(tip + line * 0.12, root, 0.036, Color(_edge, left), 0.006, 0.12)
	for s: float in [-1.0, 1.0]:
		streak(tip + side * 0.075 * s, root + side * 0.15 * s, 0.022, Color(_main, left), 0.0, 0.0)
		if _cut == &"pierce":
			for k in 2:
				var v := tip - line * (0.1 + 0.2 * k)
				streak(v, v - line * 0.2 + side * 0.2 * s, 0.05, Color(_main, left * (1.0 - 0.35 * k)), 0.004)
	star(tip, 0.24 * (0.6 + 0.4 * left), _main, left)

# ================================================================ the blades' real path
## Both blades' last positions, for the wakes that follow them: [age, right blade, left blade], oldest first.
const WAKE_LIFE := 0.2
var _wakes: Array = []

func _track_wakes(delta: float, cutting: bool) -> void:
	for w: Array in _wakes: w[0] += delta
	while not _wakes.is_empty() and float(_wakes[0][0]) > WAKE_LIFE: _wakes.pop_front()
	if cutting: _wakes.append([0.0, h.visual.blade_world(), h.visual.left_blade()])

func _draw_wakes(strength := 1.0) -> void:
	for i in range(1, _wakes.size()):
		var was := 1.0 - float(_wakes[i - 1][0]) / WAKE_LIFE
		var now := 1.0 - float(_wakes[i][0]) / WAKE_LIFE
		for side: int in [1, 2]:
			var a: PackedVector3Array = _wakes[i - 1][side]
			var b: PackedVector3Array = _wakes[i][side]
			if a.size() < 2 or b.size() < 2: continue
			sheet(a[0].lerp(a[1], 0.3), a[0].lerp(a[1], 1.2), b[0].lerp(b[1], 0.3), b[0].lerp(b[1], 1.2),
					_main if side == 1 else _deep, _edge, was * strength, now * strength)

# ================================================================ Shieldquake, as every Guardian has it
## One gold shockwave out to the real reach and sparks off the shield's rim: the look from before Astra's pack
## 20, which Lior chose for the base skill (D209). Nothing stays on the ground.
const SLAM_LIFE := 0.37
const SLAM_FIRE := Color("ff741e")

func slam(at: Vector3, reach: float) -> void:
	_begin_mode(&"slam")
	_limit(at, reach, 0.24)
	var disc := h.visual.shield_disc()
	rim = disc[0] if not disc.is_empty() else origin
	rim.y = origin.y + 0.035

## An enemy the shockwave reached: a small burst where it struck him.
func burst(at: Vector3) -> void:
	_bursts.append([at, age])
	_fresh = true  # shown at once: game time all but stops in the hit-stop that follows

func _slam() -> void:
	var t := clampf(age / SLAM_LIFE, 0.0, 1.0)
	var r := 0.22 + (radius - 0.22) * (1.0 - pow(1.0 - t, 2.8))
	var fade := 1.0 - smoothstep(0.28, 1.0, t)
	_wave(r, 0.34, SLAM_FIRE, 0.83 * fade)
	_wave(r, 0.086, IVORY, fade)
	_wave(r * 0.85, 0.035, GOLD, 0.79 * fade)
	for i in 32:
		var d := _dir(TAU * i / 32)
		if r > 0.3 and r <= _clip(TAU * i / 32):
			_fleck(origin + d * r + Vector3.UP * 0.04, -d * (0.09 + 0.19 * absf(sin(i * 17.13))), 0.029, GOLD, fade)
		if i % 2 == 0: continue
		var k := 0.5 + 0.5 * sin(i * 137.2)
		var v := d * (0.14 + k * 0.23) + Vector3.UP * (0.08 + k * 0.24)
		var p := rim + v * (0.2 + age * 4.2) - Vector3.UP * age * age * 5.0
		if p.y >= 0.02 and CombatMath.flat(p - origin).length() < _clip_to(p - origin):
			_fleck(p, v * 0.51, 0.022, IVORY, fade)
		var ray := rim + d * 0.26 - origin
		if age < 0.105 and ray.length() < _clip_to(ray):
			_fleck(rim, d * 0.26 + Vector3.UP * 0.047, 0.047, IVORY, 1.0 - age / 0.105)
	for b: Array in _bursts:
		var u := (age - float(b[1])) / 0.17
		if u > 1.0: continue
		for i in 13:
			var d := (_dir(TAU * i / 13) + Vector3.UP * (0.28 + sin(i * 3.9))).normalized()
			_fleck(b[0] + d * (0.055 + u * (0.21 + 0.14 * sin(i * 4.23))), d * 0.15 * (1.0 - u), 0.021 * (1.0 - u), IVORY if i % 3 else GOLD, 1.0 - u)

## A flat ring out to r, clear on the inside and strongest at its edge, cut at walls.
func _wave(r: float, width: float, ink: Color, a: float) -> void:
	var p := origin + Vector3.UP * 0.034
	var inner := maxf(0.0, r - width)
	for i in N:
		var j := (i + 1) % N
		if minf(_clip(TAU * i / N), _clip(TAU * j / N)) < r - 0.002: continue
		face(p + DIRS[i] * r, p + DIRS[j] * r, p + DIRS[j] * inner, p + DIRS[i] * inner, Color(ink, a), Color(ink, 0.0))

## A thin spark from p along v, fading to its tip.
func _fleck(p: Vector3, v: Vector3, width: float, ink: Color, a: float) -> void:
	var side := v.normalized().cross(Vector3(0.42, 0.62, 0.66)).normalized() * width
	tri(p - side, p + side, p + v, Color(ink, a))
	_colors[_n - 1] = Color(ink, a * 0.12)

# ================================================================ Shieldquake that breaks the ground, and the leap's landing
## The ground version (pack 20) waits for an upgrade of the skill: Hero.quake_breaks_ground (D209).
var _raise_from := 0.0
var _raise_rate := 1.0

## The leap: the shield's rim lights up just before it lands.
func start_raise(entry_frame: float, rate: float) -> void:
	_begin_mode(&"raise")
	_raise_from = entry_frame
	_raise_rate = rate

func _raise() -> void:
	var lit := smoothstep(20.0, 30.0, _raise_from + age * 60.0 * _raise_rate)
	_light_shield(lit)

func _light_shield(lit: float) -> void:
	var disc := h.visual.shield_disc()
	if disc.is_empty() or lit <= 0.01: return
	var n: Vector3 = (disc[1] as Vector3).normalized()
	var at: Vector3 = (disc[0] as Vector3) + n * 0.03
	_rim_ring(at, n, float(disc[2]) * 1.1, 0.04, _main, lit)
	star(at + n * 0.08, 0.24 * lit, _main, lit)

const LAND_LIFE := 0.42

## The blow of a landing: the upgraded Shieldquake's broken gold ground, or the ice ring of the Duelist's leap.
func land(at: Vector3, reach: float, duelist := false) -> void:
	var kept := _wakes.duplicate() if duelist else []  # the leap's sheet of ice fades under the ring
	_begin_mode(&"land")
	_wakes = kept
	_limit(at, reach, 0.24)
	_choose_inks()
	var disc := [] if twin else h.visual.shield_disc()
	rim = disc[0] if not disc.is_empty() else origin
	rim.y = origin.y + 0.05
	Fx.slam(at, reach, _main, _edge, not twin)
	if not twin: mark.quake(at, reach, _clip_to, _main)

func _land() -> void:
	var t := age / LAND_LIFE
	if t >= 1.0: return
	var fade := 1.0 - smoothstep(0.3, 1.0, t)
	var grown := 1.0 - pow(1.0 - minf(t / 0.45, 1.0), 2.0)
	var from := 0.45 if twin else 0.12  # the hit-stop holds the ring where it starts
	var r := radius * lerpf(from, 1.0, grown)
	var p := origin + Vector3.UP * 0.046
	circle(p, radius - 0.03, 0.03, Color(_main, 0.68 * fade), 2, bounds)
	circle(p, r - 0.16, 0.16 * (0.4 + 0.6 * fade), Color(_main, 0.8 * fade), 2, bounds)
	circle(p, r - 0.05, 0.05, Color(_edge, fade), 2, bounds)
	if twin:
		for i in 16:  # ice splinters stand up along the ring
			var a := i * TAU / 16.0
			var d := _dir(a)
			if r > _clip(a): continue
			var foot := p + d * r
			var tall := (0.2 + 0.16 * absf(sin(i * 4.7))) * sin(PI * minf(t * 1.2 + 0.25, 1.0))
			streak(foot, foot + d * tall * 0.5 + Vector3.UP * tall, 0.075, Color(_main if i % 2 == 0 else _deep, 0.85 * fade), 0.0)
			streak(foot, foot + d * tall * 0.45 + Vector3.UP * tall * 0.9, 0.022, Color(_edge, fade), 0.0)
		star(origin + Vector3.UP * 0.12, 0.45, _main, fade)
		return
	for i in GroundMark.SEAMS:  # light runs out along the seams the mark leaves
		var end := minf(radius * GroundMark.seam_reach(i), _clip_to(GroundMark.seam(Vector3.ZERO, i, 4, radius))) * grown
		var a := GroundMark.seam(p, i, 0, end)
		for k in range(1, 5):
			var b := GroundMark.seam(p, i, k, end)
			streak(a, b, 0.068 * (1.0 - 0.18 * (k - 1)), Color(_edge, fade), 0.05 * (1.0 - 0.21 * (k - 1)))
			a = b
		var out := (a - p).normalized()  # broken stone thrown up
		var chip := p + out * minf(0.4 + 1.1 * t, end) + Vector3.UP * (0.28 + 0.34 * absf(sin(i * 3.51))) * sin(t * PI)
		var wide := out.cross(Vector3.UP) * 0.06
		tri(chip - wide, chip + wide, chip + out * 0.1 + Vector3.UP * 0.12, Color(_main, fade))
	star(rim + Vector3.UP * 0.06, 0.72 * (0.7 + 0.3 * fade), _main, fade)

# ================================================================ Shield Bash and the broken guard
const BASH_LIFE := 0.36

## Shield Bash: a shock ring thrown off the shield's face, standing upright along the blow.
func start_bash(direction: Vector3) -> void:
	_begin_mode(&"bash")
	strike_axis = CombatMath.flat(direction).normalized()
	var disc := h.visual.shield_disc()
	origin = disc[0] if not disc.is_empty() else h.global_position + Vector3.UP * 0.5

func _bash() -> void:
	var u := age / 0.24
	if u > 1.0: return
	var fade := 1.0 - u
	_rim_ring(origin + strike_axis * (0.06 + 0.2 * u), strike_axis, lerpf(0.4, 0.86, 1.0 - fade * fade), lerpf(0.15, 0.04, u), _main, fade)
	_rim_ring(origin + strike_axis * (0.05 + 0.1 * u), strike_axis, lerpf(0.14, 0.5, u), 0.045, _edge, fade)
	star(origin + strike_axis * 0.12, 0.42, _main, fade)

const BREAK_LIFE := 0.34

## The guard is broken: a shield of amber light splits in four and falls.
func start_break(at: Vector3, from_dir: Vector3) -> void:
	_begin_mode(&"break")
	origin = at
	strike_axis = from_dir
	Fx.hits.shards(at, from_dir + Vector3.UP * 0.4, 1.3, 14, Vector2(1.2, 3.2), Vector2(0.026, 0.1), 0.42, AMBER)

func _break() -> void:
	var t := age / BREAK_LIFE
	if t >= 1.0: return
	var fade := 1.0 - t * t
	var at := origin + cam_z * 0.25
	for j in 4:
		var a := (j + 0.5) * PI * 0.5
		var d := cam_x * cos(a) + cam_y * sin(a)
		var side := d.cross(cam_z)
		var base := at + d * (0.05 + 0.2 * sin(t * PI * 0.5)) - Vector3.UP * 0.5 * t * t
		var l := base + d * 0.18 - side * 0.16
		var r := base + d * 0.2 + side * 0.16
		var far := base + d * 0.34 * (1.0 - 0.3 * t)
		face(base, l, far, r, Color(AMBER, 0.62 * fade), Color(AMBER, 0.62 * fade))
		streak(base, l, 0.026, Color(GUARDIAN_INKS[2], fade), 0.02)
		streak(l, far, 0.026, Color(AMBER, fade), 0.02)
		streak(far, r, 0.026, Color(AMBER, fade), 0.02)
		streak(r, base, 0.026, Color(GUARDIAN_INKS[2], fade), 0.02)
	star(at, 0.44 * fade, AMBER, fade)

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
		face(at + d0 * (r - width), at + d0 * r, at + d1 * r, at + d1 * (r - width), Color(col, alpha), Color(col, alpha))

# ================================================================ Breakthrough and Passing Cut
var _dash_left := 1.0  ## 1 while he runs, then falls to 0
var _dash_end := Vector3.ZERO
var _dust_at := 0.0

func start_rush(direction: Vector3) -> void:
	_begin_mode(&"rush")
	strike_axis = direction
	origin = h.global_position
	_dash_left = 1.0
	_dust_at = 0.0

func _track_rush(delta: float) -> void:
	if h.rushing():
		_dash_end = h.global_position
		var gone := CombatMath.flat(_dash_end - origin).length()
		if gone > _dust_at + 0.45:
			_dust_at = gone
			Fx.hits.dust(_dash_end, -strike_axis, 2, 0.8, 0.13, Fx.DUST_COLOR)
	else:
		_dash_left = maxf(_dash_left - delta / 0.16, 0.0)
	_track_wakes(delta, twin and h.rush_cutting())

func _rush() -> void:
	var gone := CombatMath.flat(_dash_end - origin).length()
	var fade := smoothstep(0.1, 0.4, gone) * _dash_left
	if fade > 0.0:
		var across := strike_axis.cross(Vector3.UP)
		var back := -strike_axis * minf(gone, 1.6)
		if twin:
			var at := _dash_end + Vector3.UP * 0.42
			for s: float in [-1.0, 1.0]:
				var tail := at + across * 0.2 * s + Vector3.UP * 0.1 * s
				streak(tail, tail + back, 0.13, Color(_main if s > 0.0 else _deep, 0.8 * fade), 0.0, 0.0)
				streak(tail, tail + back * 0.8, 0.028, Color(_edge, fade), 0.0, 0.0)
		else:
			for s: float in [-1.0, 1.0]:
				var wake := _dash_end + across * 0.24 * s + Vector3.UP * 0.09
				streak(wake, wake + back, 0.12, Color(_main, 0.75 * fade), 0.0, 0.05)
				streak(wake + Vector3.UP * 0.07, wake + Vector3.UP * 0.03 + back * 0.6, 0.03, Color(_edge, fade), 0.0, 0.2)
			_light_shield(0.72 * fade)
	_draw_wakes()

# ================================================================ Blade Spiral and Leaping Slash
func _charge() -> void:
	for blade: PackedVector3Array in [h.visual.blade_world(), h.visual.left_blade() if twin else PackedVector3Array()]:
		if blade.size() < 2: continue
		var k := smoothstep(0.0, 0.18, age)
		var end := blade[0].lerp(blade[1], k)
		streak(end, blade[0], 0.05 + 0.03 * k, Color(_main, 0.75 * k), 0.01, 0.3)
		star(end, 0.2 * k, _main, k)

func release(at: Vector3, reach: float, rate := 1.0) -> void:
	_begin_mode(&"spin")
	_spin_rate = rate
	swept = 0.0
	left_swept = 0.0
	_limit(at, reach, 0.51)
	var blade := h.visual.blade_world()
	trail_angle = Hero.yaw_of(blade[1] - origin) if blade.size() > 1 else h.facing_yaw
	var left := h.visual.left_blade()
	left_angle = Hero.yaw_of(left[1] - origin) if left.size() > 1 else trail_angle + PI

const WAKE_TURN := 3.8  ## how far round a wake reaches behind its blade (radians)
var _right := PackedVector3Array()
var _left := PackedVector3Array()

## Follows both blades on every tick: a late frame must not lose part of a turn.
func _track_spin() -> void:
	if age >= 0.76: return
	_right = h.visual.blade_world()
	if _right.size() > 1:
		var next := Hero.yaw_of(_right[1] - origin)
		swept = minf(WAKE_TURN, swept + absf(angle_difference(trail_angle, next)))
		trail_angle = next
	_left = h.visual.left_blade() if twin else PackedVector3Array()
	if _left.size() > 1:
		var next := Hero.yaw_of(_left[1] - origin)
		left_swept = minf(WAKE_TURN, left_swept + absf(angle_difference(left_angle, next)))
		left_angle = next

func _spin() -> void:
	var fade := 1.0 - smoothstep(0.70, 0.885, age) # two turns
	circle(origin + Vector3.UP * 0.034, radius - 0.03, 0.03, Color(_main, fade * 0.4), 2, bounds)
	_wake(_right, trail_angle, swept, fade, _main, -0.1)
	if twin: _wake(_left, left_angle, left_swept, fade, _deep, 0.12)
	for i in 12 if Game.quality == Game.Quality.LOW else 25:
		var a := i * 2.41 - age * 11.0
		var r := radius * (0.86 + 0.1 * sin(i * 13.0))
		if r > _clip(a): continue
		var d := _dir(a)
		var p := origin + d * r + Vector3.UP * (0.45 + 0.3 * sin(i * 6.0 + age * 12.0))
		streak(p, p + d.cross(Vector3.UP) * 0.15 + Vector3.UP * 0.04, 0.024, Color(_main, fade * minf(swept, 1.0)), 0.0)

const WAKE_STEPS := 40

## A ribbon round the hero that ends at the blade, cut where a wall stands.
func _wake(blade: PackedVector3Array, lead: float, turned: float, fade: float, ink: Color, lift: float) -> void:
	if blade.size() < 2 or turned < 0.05 or fade <= 0.0: return
	var y := clampf(blade[1].y - origin.y, 0.28, 0.69) + lift
	var old_in := Vector3.ZERO
	var old_out := Vector3.ZERO
	var old_limit := -1.0
	for i in WAKE_STEPS + 1:
		var t := i / float(WAKE_STEPS)  # 0 at the tail, 1 at the blade
		var a := lead - turned * (1.0 - t)
		var limit := _clip(a)
		var d := _dir(a)
		var out := origin + d * minf(radius * (0.97 - 0.05 * (1.0 - t)), limit) + Vector3.UP * (y + 0.07 * sin(a * 2.0) * (1.0 - t))
		var inner := origin + d * minf(radius * lerpf(0.9, 0.62, t), limit) + Vector3.UP * (y - 0.17 * t)
		if old_limit > 0.18 and limit > 0.18 and absf(old_limit - limit) < 0.14:
			sheet(old_in, old_out, inner, out, ink, _edge, (t - 1.0 / WAKE_STEPS) * fade, t * fade)
		old_in = inner
		old_out = out
		old_limit = limit

## Leaping Slash: both blades' sweep through the air, a broad sheet of ice behind each edge.
func start_leap() -> void:
	_begin_mode(&"leap")

# ================================================================ Crystal Flurry
const FLURRY_CUT_FRAMES := [7.0, 12.0, 17.0, 22.0, 27.0, 32.0, 37.0, 42.0, 47.0, 51.0]
const FAN_FRAME := 56.0
const FAN_FRAMES := 24.0
## The needles spread this far (radians) to each side: a little inside the hit's 60 degrees.
const FAN_HALF := 0.96
var flurry_start_frame := 0.0
## Clip speed of this cast: the slow Flurry's effects keep pace with its cuts.
var flurry_rate := 1.0
var flurry_cutoff_frame := -1.0

func start_flurry(at: Vector3, direction: Vector3, entry_frame: float, rate := 1.0) -> void:
	_begin_mode(&"flurry")
	flurry_start_frame = entry_frame
	flurry_rate = rate
	flurry_cutoff_frame = -1.0
	strike_axis = CombatMath.flat(direction).normalized()
	if strike_axis == Vector3.ZERO:
		strike_axis = Vector3.FORWARD
	_limit(at, Hero.FLURRY_FAN_REACH, 0.50)

## The fan lands: ice on the ground and in the air.
func fan_out() -> void:
	_choose_inks()
	var at := origin + Vector3.UP * 0.5
	mark.frost(origin, strike_axis, Hero.FLURRY_FAN_REACH, FAN_HALF, _clip_to, _main, _edge)
	Fx.hits.shards(at + strike_axis * 0.5, strike_axis, 0.95, 26, Vector2(4.0, 9.5), Vector2(0.03, 0.16), 0.4, _main)
	Fx.hits.dust(origin + strike_axis * 0.9, strike_axis, 6, 1.6, 0.2, Color(_edge, 0.5))
	Fx.hits.add(HitSparks.GLOW, origin + strike_axis * 0.9 + Vector3.UP * 0.05, Vector3.ZERO, Vector2(2.4, 2.4), 0.2, Color(_main, 0.8), false)

## The clip frame the effects are on.
func _flurry_frame() -> float:
	return Hero.flurry_frame(flurry_start_frame, age, flurry_rate)

func _flurry() -> void:
	var f := _flurry_frame()
	var last := flurry_cutoff_frame if flurry_cutoff_frame >= 0.0 else 999.0
	var across := strike_axis.cross(Vector3.UP).normalized()
	for j in FLURRY_CUT_FRAMES.size():  # ten needles, one hand after the other
		var cut: float = FLURRY_CUT_FRAMES[j]
		var u := (f - cut + 1.0) / 5.0
		if cut > last or u < 0.0 or u >= 1.0: continue
		var side := 1.0 if j % 2 == 0 else -1.0
		var blade := h.visual.blade_world() if j % 2 == 0 else h.visual.left_blade()
		var end := origin + strike_axis * 1.0 + across * side * 0.1 + Vector3.UP * (0.48 + 0.11 * sin(8.0 * j))
		var far := CombatMath.flat(end - origin)
		var room := _clip_to(far)
		if far.length() > room: end -= far.normalized() * (far.length() - room)
		var from := blade[0] if blade.size() > 1 else origin + Vector3.UP * 0.5
		var shown := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.4, 1.0, u))
		var ink := _main if side > 0.0 else _deep
		var tip := end + (end - from).normalized() * minf(0.24, maxf(room - far.length(), 0.0))
		streak(tip, from, 0.085, Color(ink, 0.78 * shown), 0.01)
		streak(tip, from, 0.026, Color(_edge, shown), 0.005)
		streak(end + Vector3.UP * 0.06, from + Vector3.UP * 0.1, 0.026, Color(_main, shown), 0.0)
		star(end, 0.19, ink, shown)
	if f < FAN_FRAME or f >= FAN_FRAME + FAN_FRAMES or last < FAN_FRAME: return
	var t := (f - FAN_FRAME) / FAN_FRAMES
	var out := 1.0 - pow(1.0 - minf(t / 0.3, 1.0), 2.0)
	var fade := 1.0 - smoothstep(0.45, 1.0, t)
	var heart := origin + Vector3.UP * 0.47 + cam_z * 0.5  # in front of the bodies it bursts through
	for j in 11:  # a burst of crystal, the full reach of the hit
		var share := (j - 5) / 5.0
		var d := strike_axis.rotated(Vector3.UP, share * FAN_HALF)
		var long := j % 2 == 0
		var room := _clip_to(d)
		var reach := minf((1.74 if long else 1.38) * lerpf(0.5, 1.0, out), room)
		var length := minf((0.86 if long else 0.6) * (0.55 + 0.45 * out), reach - 0.2)
		if length < 0.1: continue
		var dir := (d + Vector3.UP * 0.26 * sin(j * 3.9)).normalized()
		var tip := heart + dir * reach
		var root := tip - dir * length
		var side := dir.cross(cam_z).normalized() * (0.105 if long else 0.07)
		var waist := root + dir * length * 0.34
		tri(root, waist + side, tip, Color(_edge, fade))
		tri(root, waist - side, tip, Color(_main, fade))
		streak(tip, root - dir * 0.2, 0.05, Color(_deep, fade), 0.0, 0.0)
		streak(tip, root, 0.018, Color(Color.WHITE, fade), 0.01)
	star(heart + strike_axis * minf(0.62, _clip_to(strike_axis)), 0.6 * (0.7 + 0.3 * fade), _main, 1.0 - smoothstep(0.0, 0.5, t))

# ================================================================ Guardian's Roar
## The fallen knight behind him, and the silver shout that runs out to its reach (Astra 11, redrawn in pack 20).
const SILVER := Color("e4f7ff")
var roar_radius := 6.0
## The effect below is timed around a shout on frame 13; the shout is on Hero.ROAR_SHOUT_FRAME.
const ROAR_DELAY := Hero.ROAR_SHOUT_FRAME - 13.0
var roar_rate := 1.0

func start_roar(at: Vector3, direction: Vector3, reach := 6.0, rate := 1.0) -> void:
	_begin_mode(&"roar")
	roar_rate = rate
	origin = at
	roar_radius = reach
	radius = reach
	strike_axis = CombatMath.flat(direction).normalized()
	if strike_axis == Vector3.ZERO:
		strike_axis = Vector3.FORWARD

## Up to the shout it keeps pace with the clip; from there the shockwave runs at its own speed.
func _roar_frame() -> float:
	var shout := Hero.ROAR_SHOUT_FRAME / (60.0 * roar_rate)
	return age * 60.0 * roar_rate - ROAR_DELAY if age < shout else 13.0 + (age - shout) * 60.0

func _roar() -> void:
	var f := _roar_frame()
	var low := Game.quality == Game.Quality.LOW
	_knight(f)
	if f > 7.0 and f < 26.0:
		var lit := sin(PI * (f - 7.0) / 19.0)
		for k in 14 if low else 30:  # motes rise round them
			var d := strike_axis.rotated(Vector3.UP, k * 2.39996)
			var v := origin + d * (0.53 + 0.26 * sin(k)) + Vector3.UP * (0.18 + fmod(k * 0.778 + f * 0.056, 1.5))
			streak(v, v + Vector3.UP * 0.084, 0.014, Color(SILVER, lit), 0.003)
		var pike := h.visual.blade_world()
		if pike.size() > 1: streak(pike[1], pike[0], 0.03, Color(_edge, lit), 0.015)
		_light_shield(lit)
	if f < 13.0 or f >= 33.0: return
	var u := clampf((f - 13.0) / 10.0, 0.0, 1.0)
	var fade := 1.0 - smoothstep(23.0, 33.0, f)
	var r := 0.08 + (roar_radius - 0.08) * u
	var p := origin + Vector3.UP * 0.05
	var step := 2 if low else 1
	circle(p, roar_radius - 0.03, 0.03, Color(SILVER, 0.66 * fade), step)
	circle(p, r - 0.09, 0.09, Color(SILVER, fade), step)
	circle(p, r - 0.2, 0.05, Color(_main, 0.96 * fade), step)
	circle(p, r - 0.62, 0.42, Color(SILVER, 0.22 * fade), step)
	for n in 16 if low else 45:
		var d := strike_axis.rotated(Vector3.UP, n * 2.4)
		var at := p + d * (r - 0.28 + 0.14 * sin(n)) + Vector3.UP * (0.05 + 0.2 * absf(cos(n)))
		streak(at, at - d * 0.16 + Vector3.UP * 0.07, 0.034, Color(SILVER, fade), 0.0)
	for start: float in [13.0, 16.0]:  # his breath, two pairs of arcs
		var since := f - start
		if since < 0.0 or since >= 10.0: continue
		var mouth := origin + Vector3.UP * 0.9 + strike_axis * 0.2
		var wide := 0.19 + since * 0.094
		var ink := Color(SILVER, 1.0 - since * 0.1)
		for s: float in [-1.0, 1.0]:
			for k in 11:
				var a := strike_axis.rotated(Vector3.UP, (0.6 + 0.095 * k) * s)
				var b := strike_axis.rotated(Vector3.UP, (0.695 + 0.095 * k) * s)
				face(mouth + a * wide, mouth + a * (wide + 0.022), mouth + b * (wide + 0.022), mouth + b * wide, ink, ink)

## A faceted spectral bust above a tapering mantle, flat to the camera. x and y are in metres on that plane.
var _bust := Vector3.ZERO

func _at(x: float, y: float) -> Vector3:
	return _bust + cam_x * x + cam_y * y

func _panel(v: PackedFloat32Array, ink: Color, a: float) -> void:
	for i in range(2, v.size() - 2, 2):
		tri(_at(v[0], v[1]), _at(v[i], v[i + 1]), _at(v[i + 2], v[i + 3]), Color(ink, a))

func _trace(v: PackedFloat32Array, ink: Color, w: float, a: float) -> void:
	for i in range(0, v.size() - 2, 2):
		streak(_at(v[i], v[i + 1]), _at(v[i + 2], v[i + 3]), w, Color(ink, a), w)

func _knight(f: float) -> void:
	var rise := smoothstep(7.0, 14.0, f)
	var a := rise * (1.0 - smoothstep(17.0, 28.0, f))
	if a <= 0.0: return
	# seen from behind he would stand between the lens and the hero: there he rises beside his shoulder
	var behind := clampf(-strike_axis.dot(CombatMath.flat(cam_z).normalized()), 0.0, 1.0)
	_bust = origin - strike_axis * 0.38 - cam_x * lerpf(0.3, 1.05, behind) \
			+ cam_y * (0.93 + 0.44 * rise + 0.13 * smoothstep(18.0, 28.0, f))
	glow(_bust, 0.99, 1.22, Color(Color("99d4f9"), a * 0.57))
	for i in 9:
		var x := (i - 4) * 0.147
		var drop := 0.59 + 0.18 * sin(i * 5.5 + f * 0.15)
		face(_at(x - 0.105, 0.04), _at(x + 0.105, 0.04), _at(x * 1.26 + 0.05, -drop), _at(x * 1.26 - 0.02, -drop - 0.14),
				Color(Color("b6def2"), a * 0.68), Color(Color("bddbf7"), 0.0))
	_panel([-0.62, 0.10, 0, 0.27, 0.62, 0.1, 0.37, -0.45, 0, -0.57, -0.42, -0.42], Color("5076a0"), a * 0.8)
	for x: float in [-1.0, 1.0]:
		_panel([x * 0.22, 0.13, x * 0.56, 0.11, x * 0.76, -0.055, x * 0.68, -0.24, x * 0.36, -0.16], Color("d6e5ef"), a * 0.92)
		for i in 3:
			var y := 0.08 - 0.09 * i
			_trace([x * 0.35, y, x * 0.59, y - 0.03, x * 0.74, y - 0.14], Color.WHITE, 0.016, a)
		_trace([x * 0.47, -0.09, 0, -0.36, x * 0.41, -0.23], Color("a4d0f6"), 0.023, a)
		_panel([0, 0.55, x * 0.19, 0.49, x * 0.30, 0.29, x * 0.25, 0.015, 0, -0.17], Color("90b0cf"), a * 0.97)
		_panel([x * 0.03, 0.32, x * 0.24, 0.36, x * 0.18, 0.13, x * 0.035, 0.04], Color("304863"), a * 0.9)
		_trace([x * 0.05, 0.225, x * 0.165, 0.271], Color("fff1bc"), 0.034, a)
		_panel([x * 0.026, 0.367, x * 0.24, 0.42, x * 0.49, 0.64, x * 0.32, 0.35, 0, 0.286], Color("e3f4ff"), a * 0.99)
		_trace([0, 0.34, x * 0.24, 0.40, x * 0.49, 0.64], Color("ffe0a0"), 0.023, a)
		_trace([x * 0.024, 0.13, x * 0.166, 0.067, x * 0.265, 0.15], Color("f2faff"), 0.015, a)
	_panel([0, 0.628, 0.055, 0.405, 0, 0.25, -0.055, 0.405], Color("fff2c2"), a)
	_trace([-0.76, -0.48, -0.76, 0.62], Color("fff2be"), 0.024, a)
	_panel([-0.76, 0.92, -0.67, 0.59, -0.76, 0.52, -0.85, 0.59], Color("e5faff"), a * 0.97)
	_panel([0.35, -0.155, 0.632, -0.025, 0.915, -0.155, 0.88, -0.44, 0.632, -0.77, 0.39, -0.44], Color("698bae"), a * 0.9)
	_trace([0.35, -0.155, 0.632, -0.025, 0.915, -0.155, 0.88, -0.44, 0.632, -0.77, 0.39, -0.44, 0.35, -0.155], Color("ffe7ae"), 0.033, a)
	_panel([0.632, -0.12, 0.70, -0.29, 0.81, -0.34, 0.632, -0.585, 0.46, -0.34, 0.56, -0.29], Color("e2f4ff"), a)
	star(_at(0.632, -0.34), 0.175, Color("fff2c1"), a)

# ================================================================ the clock and the mesh
## Game time since the mesh was last built, and the age of the state it has to show.
const BUILD_EVERY := 1.0 / 60.0 - 0.001
var _since := 0.0
var _shown_age := 0.0
var _stale := false
var _fresh := false  ## something just started: it shows at once
## Meshes built so far, and the most triangles one had, for the checks.
var builds := 0
var peak_triangles := 0
var slowest_build := 0  ## microseconds

func _physics_process(delta: float) -> void:
	_fit_pose(delta)
	if mode == &"" and h.bash_ready():
		_begin_mode(&"ready")
	if _cut != &"" and _cut_age >= float(CUT_LIFE[_cut]): _cut = &""
	if mode != &"" and _over(): mode = &""
	if mode == &"" and _cut == &"":
		if surface.get_surface_count() > 0: surface.clear_surfaces()
		return
	match mode:
		&"spin": _track_spin()
		&"rush": _track_rush(delta)
		&"leap": _track_wakes(delta, true)
		&"land": if twin: _track_wakes(delta, false)
	_since = BUILD_EVERY if age == 0.0 or _fresh else _since + delta  # a new effect shows at once
	_fresh = false
	_shown_age = age
	_stale = true
	age += delta * (_spin_rate if mode == &"spin" else 1.0)
	_cut_age += delta

func _over() -> bool:
	match mode:
		&"flurry":
			var f := _flurry_frame()
			if flurry_cutoff_frame < 0.0 and h.state != Hero.State.CROSS:
				flurry_cutoff_frame = f
			return f > FAN_FRAME + FAN_FRAMES or (flurry_cutoff_frame >= 0.0 and flurry_cutoff_frame < FAN_FRAME and f > flurry_cutoff_frame + 18.0)
		&"roar": return _roar_frame() > 33.0
		&"charge": return h.state != Hero.State.CRESCENT
		&"raise": return h.state != Hero.State.COUNTER
		&"slam": return age > SLAM_LIFE
		&"land": return age > LAND_LIFE
		&"spin": return age > 0.885
		&"leap": return h.state != Hero.State.LEAP
		&"rush": return _dash_left <= 0.0 and _wakes.is_empty() and not h.rush_cutting()
		&"bash": return age > BASH_LIFE
		&"break": return age > BREAK_LIFE
		&"ready": return not h.bash_ready()
	return false

## A glint and a piece of ground mark at `at` until clear(), for the loading card (Hero.warm_effects).
func show_once(at: Vector3) -> void:
	begin()
	star(at, 0.3, GOLD, 1.0)
	upload()
	mark.show_once(at)

## Runs once after all of a late frame's ticks. Building on the ticks themselves (up to 8 in one frame,
## all but the last never seen) made a late frame later still.
func _process(_delta: float) -> void:
	if not _stale or (mode == &"" and _cut == &"") or _since < BUILD_EVERY: return
	_build()

func _build() -> void:
	_since = clampf(_since - 1.0 / 60.0, 0.0, 1.0 / 120.0)  # the rest counts: an even 60 a second on any display
	_stale = false
	builds += 1
	var began := Time.get_ticks_usec()
	begin()
	_choose_inks()
	var next_age := age
	age = _shown_age  # the tick on screen, not the coming one
	match mode:
		&"charge": _charge()
		&"raise": _raise()
		&"spin": _spin()
		&"slam": _slam()
		&"land":
			if twin: _draw_wakes()
			_land()
		&"flurry": _flurry()
		&"rush": _rush()
		&"roar": _roar()
		&"bash": _bash()
		&"break": _break()
		&"leap": _draw_wakes()
		&"ready": _ready_glint()
	if _cut != &"": _stroke()
	upload()
	peak_triangles = maxi(peak_triangles, triangles())
	slowest_build = maxi(slowest_build, Time.get_ticks_usec() - began)
	age = next_age
