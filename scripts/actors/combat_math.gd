class_name CombatMath
extends RefCounted
## Hit tests in world XZ (the ground plane, no physics queries) and the damage formula.

## Lowest damage a landed hit deals after defense.
const MIN_HIT_DAMAGE := 1.0
## Defense never takes more than the rest: this share of the hit always lands (D224).
const MIN_HIT_SHARE := 0.30


## One hit, in this order: crit, then defense (never below MIN_HIT_SHARE of the hit, or MIN_HIT_DAMAGE). Where the
## result goes (HP, or the guard meter on a blocked hit) is the target's business.
static func resolve_damage(raw: float, is_crit: bool, crit_mult: float, target_def: float) -> Dictionary:
	var pre_def := raw * crit_mult if is_crit else raw
	var after_def := maxf(maxf(MIN_HIT_DAMAGE, pre_def * MIN_HIT_SHARE), pre_def - maxf(target_def, 0.0))
	return {"raw": raw, "pre_def": pre_def, "after_def": after_def}


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## True if `target` (with radius) is within `reach` of `origin` and inside the
## arc of `arc_deg` degrees centred on `forward`.
static func in_arc(origin: Vector3, forward: Vector3, target: Vector3, target_radius: float, reach: float, arc_deg: float) -> bool:
	var to := flat(target - origin)
	var dist := to.length()
	if dist - target_radius > reach:
		return false
	if dist < 0.001:
		return true
	# widen the arc a little by the target's angular size so edge hits feel fair
	var half := deg_to_rad(arc_deg * 0.5) + atan2(target_radius, dist)
	return flat(forward).normalized().angle_to(to / dist) <= half


## Rotates `aim` up to max_deg toward the nearest valid enemy in front within range.
static func assisted_aim(origin: Vector3, aim: Vector3, enemies: Array[Node], max_deg: float, max_range: float) -> Vector3:
	var best_angle := deg_to_rad(max_deg)
	var best_dir := aim
	for e in enemies:
		var n := e as Node3D
		if n == null or not n.has_method("can_be_hit") or not n.can_be_hit():
			continue
		var to := flat(n.global_position - origin)
		var d := to.length()
		if d < 0.001 or d > max_range:
			continue
		var ang := aim.angle_to(to / d)
		if ang < best_angle:
			best_angle = ang
			best_dir = to / d
	return best_dir
