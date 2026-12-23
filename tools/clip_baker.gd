extends Node
## Clip baker: builds clips for the characters that are not the hero (monsters, Shiori, bosses)
## from their own clips, from another character's legs, and from key poses on top.
##   tools/godot.ps1 --headless -- --bake-clips              bake config/clip_bakes/*.cfg
##   tools/godot.ps1 --headless -- --bake-clips --check-only  write nothing; exit 1 if a library is stale
## The hero's moves have their own baker (tools/pose_baker.gd) and are not touched here.
##
## One .cfg per library. [settings]: section (assets.cfg), output (.res, named by that section's
## `extra_anims`). Each [clip_<name>]:
##   length     seconds (default: the base clip's)
##   loop       true for a cycle
##   reverse_of name of an earlier [clip_] in this file, or of a clip in the model: played backward, nothing else
##   base       {"clip", "from", "to"}: the model's own clip under everything; from..to seconds are
##              spread over the length (keys with "src" set the source time themselves)
##   legs       {"section", "clip", "from", "to"}: hips and legs from this character's clip instead,
##              retargeted (section = the donor; leave out for the model's own)
##   stride     with legs: swings the thighs this much wider (1 = as the donor walks)
##   ground     true: shift the hips so the lowest toe of the clip stands on the floor
##   plant      true: both feet stay where the first frame has them (plus lfoot / rfoot)
##   sway       {bone or "hips": [Vector3 amount, cycles, phase 0..1]}: sine on top, for cycles
##   keys       key poses, a list of Dictionaries:
##     t, ease  seconds; how the motion arrives: "inout" (default), "in", "out", "linear"
##     src      source time in the base clip at this key
##     hips     Vector3 metres
##     lfoot / rfoot   Vector3 metres from the planted place (with plant)
##     <Bone>   Vector3 degrees: x = pitch forward, y = turn left, z = roll right
##     A field left out of a key is interpolated between the keys that have it.
## Space: the character's own, metres: x right, y up, z forward. A bone's turn carries its children.

const DIR := "res://config/clip_bakes"
const FPS := 60.0
const LEGS := ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
## The child each bone points at, for matching bone directions between two skeletons.
const POINTS_AT := {"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase",
		"RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase"}
const NOT_BONES := ["t", "ease", "src", "hips", "lfoot", "rfoot"]

var _visuals := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await get_tree().process_frame
	var check := "--check-only" in OS.get_cmdline_user_args()
	var stale := 0
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f: String) -> bool: return f.ends_with(".cfg"))
	files.sort()
	for f: String in files:
		var cf := ConfigFile.new()
		if cf.load(DIR.path_join(f)) != OK:
			push_error("[clips] cannot read %s" % f)
			stale += 1
			continue
		var lib := _bake_library(cf)
		var out: String = cf.get_value("settings", "output")
		if check:
			var same := ResourceLoader.exists(out) and _same(lib, ResourceLoader.load(out, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary)
			print("[clips] %s: %s" % [out, "up to date" if same else "STALE, run --bake-clips"])
			stale += 0 if same else 1
		else:
			var err := ResourceSaver.save(lib, out, ResourceSaver.FLAG_COMPRESS)
			print("[clips] %s: %d clips (%s)" % [out, lib.get_animation_list().size(), error_string(err)])
			stale += 0 if err == OK else 1
	for v: CharacterVisual in _visuals.values():
		v.queue_free()
	await get_tree().process_frame
	if check:
		print("[clips] check: %d libraries, %d stale" % [files.size(), stale])
	get_tree().quit(1 if stale > 0 else 0)


func _same(a: AnimationLibrary, b: AnimationLibrary) -> bool:
	if b == null or a.get_animation_list() != b.get_animation_list():
		return false
	for n in a.get_animation_list():
		var x := a.get_animation(n)
		var y := b.get_animation(n)
		if x.get_track_count() != y.get_track_count() or absf(x.length - y.length) > 0.0001 or x.loop_mode != y.loop_mode:
			return false
		for t in x.get_track_count():
			if x.track_get_path(t) != y.track_get_path(t) or x.track_get_key_count(t) != y.track_get_key_count(t):
				return false
			for k in x.track_get_key_count(t):
				var p: Variant = x.track_get_key_value(t, k)
				var q: Variant = y.track_get_key_value(t, k)
				if p is Quaternion and (p as Quaternion).angle_to(q) > 0.003:
					return false
				if p is Vector3 and (p as Vector3).distance_to(q) > 0.05:  # the bones' own units (cm)
					return false
	return true


func _visual(section: String) -> CharacterVisual:
	if not _visuals.has(section):
		var v := CharacterVisual.new()
		v.config_section = section
		add_child(v)
		v.tree.active = false
		v.set_physics_process(false)
		_visuals[section] = v
	return _visuals[section]


# ================================================================ one library
func _bake_library(cf: ConfigFile) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var section: String = cf.get_value("settings", "section")
	for s in cf.get_sections():
		if not s.begins_with("clip_"):
			continue
		var d := {}
		for k in cf.get_section_keys(s):
			d[k] = cf.get_value(s, k)
		var made := _reversed(_source_clip(lib, section, d.reverse_of)) if d.has("reverse_of") else _bake_clip(_visual(section), section, d, s)
		lib.add_animation(StringName(s.trim_prefix("clip_")), made)
	return lib


func _source_clip(lib: AnimationLibrary, section: String, clip: String) -> Animation:
	return lib.get_animation(clip) if lib.has_animation(clip) else _visual(section).anim_player.get_animation(clip)


static func _reversed(a: Animation) -> Animation:
	var out := a.duplicate(true) as Animation
	for t in a.get_track_count():
		for k in a.track_get_key_count(t):
			out.track_remove_key(t, 0)
		for k in a.track_get_key_count(t):
			out.track_insert_key(t, maxf(a.length - a.track_get_key_time(t, k), 0.0), a.track_get_key_value(t, k))
	return out


func _bake_clip(vis: CharacterVisual, section: String, d: Dictionary, title: String) -> Animation:
	var sk := vis.skeleton
	var base: Dictionary = d.get("base", {})
	var base_clip: String = base.get("clip", "idle")
	var src := vis.anim_player.get_animation(base_clip)
	var length: float = d.get("length", src.length)
	var loop: bool = d.get("loop", false)
	var keys: Array = d.get("keys", [])
	var legs: Dictionary = d.get("legs", {})
	var donor: CharacterVisual = _visual(legs.get("section", section)) if not legs.is_empty() else null
	var frames := roundi(length * FPS)
	var poses: Array = []  # per frame: {bone index: local Quaternion}, "hips": local position
	var feet0 := []
	var lift := 0.0
	var toe_path := []
	for pass_i in (2 if d.get("ground", false) else 1):
		poses.clear()
		feet0.clear()
		toe_path.clear()
		var low := INF
		for f in frames + 1:
			var t := length * float(f) / float(frames)
			var u := t / length
			var from: float = base.get("from", 0.0)
			var st: float = lerpf(from, base.get("to", src.length), u)
			st = _field(keys, "src", t, st)
			_pose(vis, base_clip, st)
			if donor:
				var dl := donor.anim_player.get_animation(legs.clip).length
				_take_legs(vis, donor, legs.clip, lerpf(legs.get("from", 0.0), legs.get("to", dl), u))
				_widen_stride(vis, d.get("stride", 1.0))
			var hips: Vector3 = _field(keys, "hips", t, Vector3.ZERO) + Vector3(0, lift, 0)
			var sway: Dictionary = d.get("sway", {})
			if sway.has("hips"):
				hips += _wave(sway["hips"], u)
			if feet0.is_empty() and d.get("plant", false):
				if lift != 0.0:
					_move_hips(vis, Vector3(0, lift, 0))
				feet0 = [_g(vis, "LeftFoot"), _g(vis, "RightFoot")]
				if lift != 0.0:
					_move_hips(vis, Vector3(0, -lift, 0))
			_move_hips(vis, hips)
			_turn_bones(vis, keys, sway, t, u)
			if not feet0.is_empty():
				_leg_ik(vis, "Left", feet0[0], _field(keys, "lfoot", t, Vector3.ZERO))
				_leg_ik(vis, "Right", feet0[1], _field(keys, "rfoot", t, Vector3.ZERO))
			var toes := []
			for toe in ["LeftToeBase", "RightToeBase"]:
				toes.append(_g(vis, toe).origin)
				low = minf(low, toes[-1].y)
			toe_path.append(toes)
			var p := {"hips": sk.get_bone_pose_position(sk.find_bone("Hips"))}
			for b in sk.get_bone_count():
				p[b] = sk.get_bone_pose_rotation(b)
			poses.append(p)
		if pass_i == 0 and d.get("ground", false):
			var stand := minf(_rest(vis, "LeftToeBase").origin.y, _rest(vis, "RightToeBase").origin.y)
			lift = stand - low
	if loop:
		_close_loop(poses, sk.get_bone_count())
	print("[clips]   %s: %.2f s, hips shifted %.3f m%s" % [title, length, lift,
			", ground speed %.2f m/s (ref_speed)" % _ground_speed(toe_path) if loop and donor else ""])
	return _write(vis, src, poses, length, loop)


## How fast the ground runs under the planted foot at normal speed: the clip's ref_speed.
func _ground_speed(path: Array) -> float:
	var low := INF
	for toes: Array in path:
		low = minf(low, minf(toes[0].y, toes[1].y))
	var sum := 0.0
	var n := 0
	for i in range(1, path.size()):
		for k in 2:
			if path[i][k].y < low + 0.015 and path[i - 1][k].y < low + 0.015:
				sum += (path[i - 1][k].z - path[i][k].z) * FPS
				n += 1
	return sum / maxf(n, 1)


## A cycle's last frame is its first: the small leftover gap is spread over the last tenth.
func _close_loop(poses: Array, bones: int) -> void:
	var n := poses.size() - 1
	var span := maxi(int(n * 0.12), 1)
	var gap_p: Vector3 = poses[0]["hips"] - poses[n]["hips"]
	var end: Dictionary = poses[n].duplicate()
	for i in range(n - span, n + 1):
		var w := smoothstep(0.0, 1.0, float(i - (n - span)) / float(span))
		poses[i]["hips"] += gap_p * w
		for b in bones:
			var gap: Quaternion = (poses[0][b] as Quaternion) * (end[b] as Quaternion).inverse()
			poses[i][b] = (Quaternion.IDENTITY.slerp(gap, w) * (poses[i][b] as Quaternion)).normalized()


func _write(vis: CharacterVisual, src: Animation, poses: Array, length: float, loop: bool) -> Animation:
	var sk := vis.skeleton
	var prefix := ""
	for t in src.get_track_count():
		var path := String(src.track_get_path(t))
		if path.ends_with(":Hips"):
			prefix = path.trim_suffix("Hips")
			break
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var dt := length / float(poses.size() - 1)
	var pt := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, NodePath(prefix + "Hips"))
	for f in poses.size():
		a.position_track_insert_key(pt, f * dt, poses[f]["hips"])
	for b in sk.get_bone_count():
		var tr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath(prefix + sk.get_bone_name(b)))
		var still := true
		for f in poses.size():
			still = still and (poses[f][b] as Quaternion).angle_to(poses[0][b]) < 0.0005
		for f in (1 if still else poses.size()):
			a.rotation_track_insert_key(tr, f * dt, (poses[f][b] as Quaternion).normalized())
	return a


# ================================================================ posing
## Poses the skeleton from a clip, read straight from its tracks (no tree, no player).
func _pose(vis: CharacterVisual, clip: String, t: float) -> void:
	var sk := vis.skeleton
	var a := vis.anim_player.get_animation(clip)
	t = clampf(t, 0.0, a.length)
	sk.reset_bone_poses()
	for tr in a.get_track_count():
		var path := a.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var b := sk.find_bone(String(path.get_subname(0)))
		if b < 0:
			continue
		match a.track_get_type(tr):
			Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(b, a.rotation_track_interpolate(tr, t))
			Animation.TYPE_POSITION_3D:
				if String(path.get_subname(0)) == "Hips":
					sk.set_bone_pose_position(b, a.position_track_interpolate(tr, t))


## The character's own space (x right, y up, z forward) from the skeleton's.
func _space(vis: CharacterVisual) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * vis.global_transform.affine_inverse() * vis.skeleton.global_transform


func _own(vis: CharacterVisual, x: Transform3D) -> Transform3D:
	var g := _space(vis) * x
	# _space turns -Z forward into +Z forward, which leaves x pointing left: mirror-free, so
	# "right" is -x there; the callers' vectors go through _dir()
	return Transform3D(g.basis.orthonormalized(), g.origin)


func _g(vis: CharacterVisual, bone: String) -> Transform3D:
	return _own(vis, vis.skeleton.get_bone_global_pose(vis.skeleton.find_bone(bone)))


func _rest(vis: CharacterVisual, bone: String) -> Transform3D:
	return _own(vis, vis.skeleton.get_bone_global_rest(vis.skeleton.find_bone(bone)))


## A config vector (x right) in the space of _own (x left).
func _dir(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


func _set_g_rot(vis: CharacterVisual, bone: String, want: Basis) -> void:
	var sk := vis.skeleton
	var b := sk.find_bone(bone)
	var inv := _space(vis).basis.orthonormalized().inverse()
	var parent := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(b, (pg.inverse() * inv * want).get_rotation_quaternion())


func _move_hips(vis: CharacterVisual, off: Vector3) -> void:
	if off == Vector3.ZERO:
		return
	var sk := vis.skeleton
	var b := sk.find_bone("Hips")
	var parent := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	sk.set_bone_pose_position(b, sk.get_bone_pose_position(b) + (_space(vis) * pg).basis.inverse() * _dir(off))


func _take_legs(vis: CharacterVisual, donor: CharacterVisual, clip: String, t: float) -> void:
	# the upper body keeps its own world pose; the hips and legs take the donor's
	var chest := _g(vis, "Spine02").basis
	if donor == vis:
		var keep := {}
		var sk0 := vis.skeleton
		for b in sk0.get_bone_count():
			keep[b] = sk0.get_bone_pose_rotation(b)
		_pose(vis, clip, t)
		for b in sk0.get_bone_count():
			if not (sk0.get_bone_name(b) in LEGS or sk0.get_bone_name(b) == "Hips"):
				sk0.set_bone_pose_rotation(b, keep[b])
	else:
		_pose(donor, clip, t)
		var d_leg := _leg_length(donor)
		var travel := _g(donor, "Hips").origin - _rest(donor, "Hips").origin
		var d_hips := _g(donor, "Hips").basis * _rest(donor, "Hips").basis.inverse()
		var goal := _rest(vis, "Hips").origin + travel * (_leg_length(vis) / d_leg)
		var delta := goal - _g(vis, "Hips").origin
		_move_hips(vis, _dir(delta))
		_set_g_rot(vis, "Hips", d_hips * _rest(vis, "Hips").basis)
		for bone: String in LEGS:
			var turn := _g(donor, bone).basis * _rest(donor, bone).basis.inverse()
			var match_dir := Basis.IDENTITY
			if POINTS_AT.has(bone):
				match_dir = Basis(Quaternion(_points(vis, bone), _points(donor, bone)))
			_set_g_rot(vis, bone, turn * match_dir * _rest(vis, bone).basis)
	_set_g_rot(vis, "Spine02", chest)


func _widen_stride(vis: CharacterVisual, stride: float) -> void:
	if is_equal_approx(stride, 1.0):
		return
	for side in ["Left", "Right"]:
		var foot := _g(vis, side + "Foot").basis
		var thigh := _g(vis, side + "Leg").origin - _g(vis, side + "UpLeg").origin
		var swing := atan2(thigh.z, -thigh.y)
		_set_g_rot(vis, side + "UpLeg", Basis(Vector3.RIGHT, -swing * (stride - 1.0)) * _g(vis, side + "UpLeg").basis)
		_set_g_rot(vis, side + "Foot", foot)


func _points(vis: CharacterVisual, bone: String) -> Vector3:
	return (_rest(vis, POINTS_AT[bone]).origin - _rest(vis, bone).origin).normalized()


func _leg_length(vis: CharacterVisual) -> float:
	return _rest(vis, "LeftUpLeg").origin.distance_to(_rest(vis, "LeftLeg").origin) \
			+ _rest(vis, "LeftLeg").origin.distance_to(_rest(vis, "LeftFoot").origin)


func _turn_bones(vis: CharacterVisual, keys: Array, sway: Dictionary, t: float, u: float) -> void:
	var sk := vis.skeleton
	for b in sk.get_bone_count():  # parents come before their children
		var bone := sk.get_bone_name(b)
		var deg: Vector3 = _field(keys, bone, t, Vector3.ZERO)
		if sway.has(bone):
			deg += _wave(sway[bone], u)
		if deg == Vector3.ZERO:
			continue
		# own space here: x left, y up, z forward. Forward pitch turns up toward forward.
		var turn := Basis(Vector3.UP, deg_to_rad(deg.y)) * Basis(Vector3.RIGHT, deg_to_rad(deg.x)) \
				* Basis(Vector3.BACK, deg_to_rad(deg.z))
		_set_g_rot(vis, bone, turn * _g(vis, bone).basis)


func _wave(w: Array, u: float) -> Vector3:
	return (w[0] as Vector3) * sin(TAU * (float(w[1]) * u + float(w[2])))


## Puts a foot at its planted place plus `off`, keeping the planted foot's own angle.
func _leg_ik(vis: CharacterVisual, side: String, planted: Transform3D, off: Vector3) -> void:
	var goal := planted.origin + _dir(off)
	var hip := _g(vis, side + "UpLeg")
	var knee := _g(vis, side + "Leg")
	var foot := _g(vis, side + "Foot")
	var a := hip.origin.distance_to(knee.origin)
	var c := knee.origin.distance_to(foot.origin)
	var to := goal - hip.origin
	var dist := clampf(to.length(), absf(a - c) + 0.001, (a + c) * 0.999)
	var dir := to.normalized()
	var pole := knee.origin - (hip.origin + foot.origin) * 0.5
	pole += Vector3(0, 0, 0.05)  # knees bend forward even when the leg starts straight
	pole = (pole - dir * pole.dot(dir)).normalized()
	var along := (a * a - c * c + dist * dist) / (2.0 * dist)
	var knee_at := hip.origin + dir * along + pole * sqrt(maxf(a * a - along * along, 0.0))
	_set_g_rot(vis, side + "UpLeg", Basis(Quaternion((knee.origin - hip.origin).normalized(), (knee_at - hip.origin).normalized())) * hip.basis)
	knee = _g(vis, side + "Leg")
	foot = _g(vis, side + "Foot")
	_set_g_rot(vis, side + "Leg", Basis(Quaternion((foot.origin - knee.origin).normalized(), (hip.origin + dir * dist - knee.origin).normalized())) * knee.basis)
	_set_g_rot(vis, side + "Foot", planted.basis)


# ================================================================ keys
func _field(keys: Array, name: String, t: float, missing: Variant) -> Variant:
	var prev: Variant = null
	var prev_t := 0.0
	for k: Dictionary in keys:
		if not k.has(name):
			continue
		var kt := float(k.t)
		if kt >= t:
			if prev == null or kt - prev_t < 0.0001:
				return k[name]
			return lerp(prev, k[name], _ease(String(k.get("ease", "inout")), (t - prev_t) / (kt - prev_t)))
		prev = k[name]
		prev_t = kt
	return missing if prev == null else prev


func _ease(kind: String, x: float) -> float:
	match kind:
		"linear": return x
		"in": return x * x * x
		"out": return 1.0 - pow(1.0 - x, 3.0)
	return x * x * (3.0 - 2.0 * x)
