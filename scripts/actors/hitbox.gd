class_name Hitbox
extends RefCounted
## Exact hit shapes, all in world space, no physics engine:
##  - a weapon or hand is a line segment with a radius (a capsule),
##  - a body hurtbox is a capsule that follows the animated bones,
##  - an attack is tested SWEPT: from last frame's segment to this frame's, in
##    several steps, so a fast swing can never pass through a body between frames.


## Closest points between segments p1-q1 and p2-q2 (Ericson, Real-Time Collision Detection 5.1.9).
## Returns [point_on_first, point_on_second].
static func closest_points(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> Array:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 1e-9 and e <= 1e-9:
		return [p1, p2]
	if a <= 1e-9:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 1e-9:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			s = clampf((b * f - c * e) / denom, 0.0, 1.0) if denom > 1e-9 else 0.0
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	return [p1 + d1 * s, p2 + d2 * t]


static func seg_seg_dist(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var cp := closest_points(p1, q1, p2, q2)
	return (cp[0] as Vector3).distance_to(cp[1])


## Distance from a point to a flat disc (centre c, unit normal n, radius r).
static func point_disc_dist(p: Vector3, c: Vector3, n: Vector3, r: float) -> float:
	var d := p - c
	var h := d.dot(n)
	var radial := (d - n * h).length()
	return Vector2(h, maxf(radial - r, 0.0)).length()


## Closest distance from segment a-b to a flat disc; returns [distance, point on the segment].
static func seg_disc(a: Vector3, b: Vector3, c: Vector3, n: Vector3, r: float) -> Array:
	var ha := (a - c).dot(n)
	var hb := (b - c).dot(n)
	if ha * hb <= 0.0 and absf(ha - hb) > 1e-6:
		# crosses the disc's plane: inside the rim = touching
		var p := a.lerp(b, ha / (ha - hb))
		if (p - c).length() <= r:
			return [0.0, p]
	var best := INF
	var best_p := a
	for i in 13:
		var p := a.lerp(b, float(i) / 12.0)
		var dd := point_disc_dist(p, c, n, r)
		if dd < best:
			best = dd
			best_p = p
	return [best, best_p]


## Swept test against a flat disc (a shield), like sweep(). Returns the contact or null.
static func sweep_disc(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, sr: float,
		c: Vector3, n: Vector3, r: float, steps := 4) -> Variant:
	var prev_b := b0
	for i in steps + 1:
		var u := float(i) / steps
		var a := a0.lerp(a1, u)
		var b := b0.lerp(b1, u)
		var hit: Array = seg_disc(a, b, c, n, r)
		if float(hit[0]) <= sr:
			return hit[1]
		if i > 0:
			var tp: Array = seg_disc(prev_b, b, c, n, r)
			if float(tp[0]) <= sr:
				return tp[1]
		prev_b = b
	return null


## Swept capsule test. The attacking segment moves from (a0, b0) to (a1, b1) with radius r;
## the target is the capsule c0-c1 with radius cr. Checks `steps` in-between poses plus the
## path of each end, so nothing tunnels. Returns the contact point, or null when it misses.
static func sweep(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, r: float,
		c0: Vector3, c1: Vector3, cr: float, steps := 4) -> Variant:
	var reach := r + cr
	var prev_a := a0
	var prev_b := b0
	for i in steps + 1:
		var u := float(i) / steps
		var a := a0.lerp(a1, u)
		var b := b0.lerp(b1, u)
		var cp := closest_points(a, b, c0, c1)
		if (cp[0] as Vector3).distance_to(cp[1]) <= reach:
			return cp[0]
		if i > 0:
			# the tip's path between the two poses (where a swing is fastest)
			var tp := closest_points(prev_b, b, c0, c1)
			if (tp[0] as Vector3).distance_to(tp[1]) <= reach:
				return tp[0]
		prev_a = a
		prev_b = b
	return null
