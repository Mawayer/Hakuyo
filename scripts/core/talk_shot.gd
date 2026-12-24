class_name TalkShot
extends RefCounted
## Where the camera stands for a talk (D213): one framed shot of the speaker's face and the hero together, over the
## talk box and left of the answers. The same shot from both cameras.

## A lens a little longer than the over-the-shoulder one: faces keep their shape up close.
const LENS_DEG := 28.0
const PITCH_DEG := -9.0
## The part of the screen the two may fill, from the middle: x -1..1, y -1 (bottom)..1. The talk box begins at y -0.46, the
## answers at x 0.23.
const LEFT := -0.86
const RIGHT := 0.16
const TOP := 0.80
const BOTTOM := -0.36
const MIDDLE := -0.10  ## where the pair stands when there is room to choose
const CUT := 0.2  ## of a body's height, from the feet: it may go behind the box
const HERO_TALL := 1.24
const HERO_WIDE := 0.62
const NEAREST := 2.0  ## m from the lens to whoever stands closer
const FACE_OFF := deg_to_rad(36.0)  ## the camera stands this far beside the way the face looks: three quarters of it
const THING_OFF := deg_to_rad(108.0)  ## with a thing, this far beside the hero's back: his own face shows
const STEP := deg_to_rad(5.0)
## Scenery this near (m) the line to the middle of the two is drawn as a screen door (land.scn), so it hides less.
const DOOR := 1.0

## Who speaks: their feet, the way their face looks (radians, NAN for a thing), and how tall and wide they are.
var at := Vector3.ZERO
var face := NAN
var tall := 1.2
var wide := 0.7
## The hero's feet.
var hero := Vector3.ZERO
## What stands around them: [triangles, the way from the map into them, whether it turns into a screen door].
var scenery: Array[Array] = []

var view := Transform3D.IDENTITY
var score := -INF


## The best place for the camera, of one every five degrees around the speaker's face. `now` is where it looks from today:
## of two good shots the one that turns less wins.
func find(now: Basis, aspect: float) -> void:
	var way := CombatMath.flat(hero - at)
	var to_hero := atan2(way.x, way.z)
	var today := atan2(now.z.x, now.z.z)
	var person := is_finite(face)
	var most := 14 if person else 28
	var tries: Array[Array] = []
	for i in range(-most, most + 1):
		var yaw := (face if person else to_hero) + i * STEP
		var v := _fit(yaw, aspect)
		var s := -pow((absf(i * STEP) - (FACE_OFF if person else THING_OFF)) / 0.55, 2.0)
		s -= 5.0 * _covered(v, aspect)
		if _spot(v, hero, aspect).x < _spot(v, at, aspect).x:
			s += 0.25  # the hero on the left, as one reads: he, then who answers him
		s += 0.25 * cos(angle_difference(yaw, today))
		tries.append([s, v])
	tries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	score = -INF
	for t in tries:
		if t[0] <= score:
			break  # what stands in the way only takes off
		view = t[1] if score == -INF else view
		var s: float = t[0] - 3.0 * _hidden(t[1])
		if s > score:
			score = s
			view = t[1]


## The camera at `yaw` (the way from the speaker to it), moved until both stand in their part of the screen.
func _fit(yaw: float, aspect: float) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(PITCH_DEG), yaw, 0.0))
	var t := tan(deg_to_rad(LENS_DEG) * 0.5)
	var middle := (at + hero) * 0.5 + Vector3.UP * tall * 0.6
	var v := Transform3D(b, middle + b.z * 4.0)
	for i in 8:
		var r := _rect(v, at, tall, wide, aspect).merge(_rect(v, hero, HERO_TALL, HERO_WIDE, aspect))
		var grow := maxf(r.size.x / (RIGHT - LEFT), r.size.y / (TOP - BOTTOM))
		var depth := (v.origin - middle).dot(b.z)
		var first := minf((v.origin - at).dot(b.z), (v.origin - hero).dot(b.z))
		var back := maxf(depth * (grow - 1.0), NEAREST - first)
		var want := Vector2(clampf(MIDDLE, LEFT + r.size.x * 0.5, RIGHT - r.size.x * 0.5), (TOP + BOTTOM) * 0.5)
		var off := r.get_center() - want
		v.origin += b.z * back + b.x * off.x * t * aspect * depth + b.y * off.y * t * depth
	return v


## A point on the screen, -1..1 each way.
func _spot(v: Transform3D, p: Vector3, aspect: float) -> Vector2:
	var q := v.affine_inverse() * p
	var t := tan(deg_to_rad(LENS_DEG) * 0.5) * maxf(-q.z, 0.05)
	return Vector2(q.x / (t * aspect), q.y / t)


## A body's place on the screen, from above its feet to the crown.
func _rect(v: Transform3D, feet: Vector3, height: float, width: float, aspect: float, from := CUT) -> Rect2:
	var side := v.basis.x * width * 0.5
	var low := feet + Vector3.UP * height * from
	var top := feet + Vector3.UP * height
	return Rect2(_spot(v, low - side, aspect), Vector2.ZERO).expand(_spot(v, low + side, aspect)) \
			.expand(_spot(v, top - side, aspect)).expand(_spot(v, top + side, aspect))


## How much of the speaker's head the hero hides, 0..1.
func _covered(v: Transform3D, aspect: float) -> float:
	if (v.origin - hero).dot(v.basis.z) > (v.origin - at).dot(v.basis.z):
		return 0.0
	var head := _rect(v, at, tall, wide, aspect, 0.55)
	return head.intersection(_rect(v, hero, HERO_TALL, HERO_WIDE, aspect)).get_area() / maxf(head.get_area(), 0.0001)


## How much of the two heads the scenery hides, 0..1; the speaker's counts twice. A statue is scenery itself, and only the
## hero's counts there.
func _hidden(v: Transform3D) -> float:
	var sum := 0.0
	var all := 0.0
	for who: Array in [[at, tall, wide, 2.0 if is_finite(face) else 0.0], [hero, HERO_TALL, HERO_WIDE, 1.0]]:
		for up: float in [0.6, 0.78, 0.95]:
			for side: float in [-0.3, 0.0, 0.3]:
				all += who[3]
				if who[3] > 0.0:
					sum += who[3] * _in_the_way(v, who[0] + Vector3.UP * who[1] * up + v.basis.x * who[2] * side, who[2] * 0.5)
	return sum / all


## 1 when something solid stands before `p`, less for what the screen door thins out.
func _in_the_way(v: Transform3D, p: Vector3, body: float) -> float:
	var way := p - v.origin
	var from := v.origin + way * near_of(v) / way.dot(-v.basis.z)
	var to := p - way.normalized() * body
	var worst := 0.0
	for s in scenery:
		var into: Transform3D = s[1]
		var hit: Dictionary = (s[0] as TriangleMesh).intersect_segment(into * from, into * to)
		if hit.is_empty():
			continue
		if not s[2]:
			return 1.0
		var on: Vector3 = into.affine_inverse() * (hit.position as Vector3) - v.origin
		var clear := clear_of(v) + Vector3.UP * 0.79 - v.origin
		clear *= on.dot(v.basis.z) / clear.dot(v.basis.z)
		worst = maxf(worst, 0.3 if on.distance_to(clear) < DOOR else 1.0)
	return worst


## Nothing nearer than this is drawn (m): the poles and nets between the camera and the two. Never as far as the ground at
## the bottom of the picture.
func near() -> float:
	return near_of(view)


func near_of(v: Transform3D) -> float:
	var out := v.basis.z
	var first := minf((v.origin - at).dot(out) - wide, (v.origin - hero).dot(out) - HERO_WIDE)
	var half := deg_to_rad(LENS_DEG) * 0.5
	var ground := (v.origin.y - maxf(at.y, hero.y) - 0.3) / sin(half - deg_to_rad(PITCH_DEG)) * cos(half)
	return maxf(minf(first, ground) - 0.1, 0.1)


## Where the scenery must be clear before the camera (land.scn draws what stands there as a screen door): between the two,
## as far as the farther one. With a statue or a lantern it is the hero.
func clear_point() -> Vector3:
	return clear_of(view)


func clear_of(v: Transform3D) -> Vector3:
	if wide > 1.0 or not is_finite(face):
		return hero
	var out := v.basis.z
	var p := (at + hero) * 0.5 - out * absf((hero - at).dot(out)) * 0.5
	return Vector3(p.x, minf(at.y, hero.y), p.z)
