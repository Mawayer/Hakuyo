extends Node
## Pose baker: builds hand-made hero moves from key poses.
##   run_game.bat -- --bake-moves            bake config/hero_moves/*.cfg -> moves.res
##   run_game.bat -- --bake-moves --probe    print the body's measurements (actor space)
##   run_game.bat -- --bake-moves --check-only   write nothing; exit 1 if moves.res is stale
##
## Every vector in config/hero_moves/*.cfg is in the hero's own space, in metres:
##   x = to the hero's right, y = up from the floor, z = forward (toward the aim).
## A key pose (one Dictionary in a move's `keys` list) can set:
##   t       time in seconds (required)
##   ease    how the motion arrives at this key: "inout" (default), "in", "out", "linear"
##   hand    right hand (grip) position          blade   direction of the blade
##   edge    direction the cutting edge faces (the way the cut travels)
##   elbow   right elbow hint (direction from the shoulder)
##   shield  left shield centre position         face    direction the shield's face points
##   lelbow  left elbow hint
##   drop    hips lower by this (m)              step    hips forward by this (m)
##   twist   upper body turn (deg, + = to the hero's left), spread over hips and spine
##   lean    forward lean (deg)                  head    extra head turn (deg, + = left)
##   shield_across   direction the left forearm runs (elbow to hand), default across the body
##   lhand   left wrist position: puts the left hand there instead of placing the shield
##           (the shield's face / shield_across still turn the hand; for the bare fists)
##   lfoot / rfoot   foot offset from where it stands in the base pose
## A move can also have its own `feet` key list ({"t", "ease", "lfoot", "rfoot"}), timed
## apart from the arms: steps that go with the game's lunge (the feet stay planted on the
## floor while the hero moves, and travel only while lifted).
## A move with `loop=true` is baked as a looping clip (e.g. the combat idle); its last key
## should repeat its first so the loop has no seam.
## A move with `weapon="prop_pike"` is baked (and its clearance checked) with that weapon
## in the hand instead of the sword (the Lancer's knight_* moves); both hold the blade on
## one axis. A [clip_*] section takes `weapon=` too.
## A move with `grip=1` (or -1) keeps the right hand that way round on the blade direction:
## for a bare fist, where "blade" is the thumb's side and "edge" the knuckles, which (unlike
## a two-edged blade's edges) must not swap.
## "base" = the value in the base pose (settings base_clip, the model's own idle_stance).
## "idle" (or a missing field on a move's first key) = the value in the rest pose: the
## first key of the move named by settings rest_move (the combat idle), so every move
## starts from the side-held guard; end a move on "idle" to come back to it. Missing
## fields on later keys keep the previous key's value.
## Each frame is also checked for clearance (blade against the shield, the head and the
## torso; the right forearm against the shield): the closest gap of each move is printed,
## with a WARNING when the blade or arm passes through the shield.
## Each arm is solved with two-bone IK; the hand is turned so the real blade / shield
## points where the key says; half the wrist roll goes into the forearm.
##
## A [clip_<name>] section with only `reverse_of="<clip>"` is that gait from its end, for stepping backward.
## Any other [clip_<name>] section re-bakes one of the model's own clips under <name> (replacing it,
## see character_visual.gd _merge_extra_anims) with an arm held still against the body,
## e.g. the roll, whose left arm swung the buckler and hand through the head:
##   source     the model's clip (read from the model file, never from an earlier bake)
##   arm        a key pose (fields as in a move; "idle" = the combat idle's first key): it
##              places the held arms, kept in the shoulders' space (so they stay where they
##              are against the moving body)
##   arms       "left" (default: the shield arm) or "both" (the sword arm too)
##   blend_in   [from, to] clip seconds: the arm goes from the clip's own pose to the held one
##   blend_out  [from, to] clip seconds: and back (leave out to hold it to the end)

const MOVES_DIR := "res://config/hero_moves"
const SHARED_FILE := "shared.cfg"
const DEFAULT_FILES := ["shared.cfg", "wanderer.cfg", "guardian.cfg", "duelist.cfg", "legacy.cfg"]
## Default direction the left forearm runs (elbow to hand) when a key doesn't say: across
## the body to the right, for a shield held in front. A shield held out at the side needs
## its own (shield_across), roughly at right angles to its face.
const SHIELD_ACROSS := Vector3(1, 0.15, 0)
const FPS := 60.0

var hero: Hero
var vis: CharacterVisual
var sk: Skeleton3D
var ap: AnimationPlayer
var bone := {}
var base_rot := {}
var base_pos := {}
var base := {}  # base pose values in actor space
var rest := {}  # rest pose values (the rest_move's first key), actor space
var _resting := false  # resolving a move that starts from the rest pose
var _grip_sign := 0.0  # which edge of the two-edged blade the last frame used (0 = none yet)
var _fixed_grip := 0.0  # the move's grip setting (0 = free, the two-edged blade)
var _last_roll := {}  # forearm bone -> the hand's roll (rad, unwrapped) the frame before
## every baked frame so far: [hand, blade, right hand basis, _last_roll]. A clip that starts
## in a pose an earlier clip passed through (the rest pose, a chain pose) takes that clip's
## grip and wrist roll, so the two clips join without the hand or forearm turning.
var _memo := []
var _recording := false
var foot_base := {}  # bone -> [skeleton-space position, global basis]
# props in their hand bone's space
var blade_h := Vector3.ZERO
var edge_h := Vector3.ZERO
var grip_h := Vector3.ZERO
var shield_c_h := Vector3.ZERO
var shield_n_h := Vector3.ZERO
var larm_h := Vector3.ZERO
var _track_prefix := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in 10:
		await get_tree().process_frame
	hero = get_tree().get_first_node_in_group("hero") as Hero
	for m in get_tree().get_nodes_in_group("enemy"):
		m.set_physics_process(false)
		m.visible = false
		m.global_position = Vector3(30, 0, 30)
	# the Guardian carries the shield, so the shield clearance checks run
	hero.switch_class(Hero.Role.LANCER)
	hero.visual.set_weapon(&"prop_sword")  # the base pose and blade are measured with the sword
	hero.set_physics_process(false)
	hero.set_process(false)
	hero.global_position = Vector3.ZERO
	hero.rotation = Vector3.ZERO
	hero.facing_yaw = 0.0
	vis = hero.visual
	sk = vis.skeleton
	ap = vis.anim_player
	vis.set_weapon_drawn(true)
	vis.tree.active = false
	for i in sk.get_bone_count():
		bone[sk.get_bone_name(i)] = i
	var moves_dir := _arg_value("--moves-dir=", MOVES_DIR)
	var cfg := _load_moves(moves_dir)
	if cfg == null:
		get_tree().quit(1)
		return
	var base_clip: String = cfg.get_value("settings", "base_clip", "idle_stance")
	var base_time: float = cfg.get_value("settings", "base_time", 0.0)
	await _capture_base(base_clip, base_time)
	_measure_props()
	_fill_base()
	if "--probe" in OS.get_cmdline_user_args():
		_probe()
		get_tree().quit(0)
		return
	var out: String = cfg.get_value("settings", "output", "res://assets/characters/hero/moves.res")
	var rest_move: String = cfg.get_value("settings", "rest_move", "")
	if rest_move != "" and cfg.has_section("move_" + rest_move):
		var rk: Array = cfg.get_value("move_" + rest_move, "keys", [])
		if not rk.is_empty():
			rest = _resolve([rk[0]])[0]
			rest.erase("t")
			rest.erase("ease")
	var lib := AnimationLibrary.new()
	for section in cfg.get_sections():
		if not String(section).begins_with("move_"):
			continue
		var anim_name := String(section).substr(5)
		var keys: Array = cfg.get_value(section, "keys", [])
		_baking = anim_name
		var loop: bool = cfg.get_value(section, "loop", false)
		_resting = anim_name != rest_move
		_fixed_grip = float(cfg.get_value(section, "grip", 0.0))
		# the weapon in the hand while baking (blade line, clearance checks): weapon="prop_pike"
		if vis.set_weapon(StringName(cfg.get_value(section, "weapon", "prop_sword"))):
			_measure_blade()
		lib.add_animation(StringName(anim_name), _bake(keys, cfg.get_value(section, "feet", []), loop, anim_name in ["counter", "knight_aegis"]))
		_resting = false
		_fixed_grip = 0.0
		print("[bake] %s: %d keys, %.2f s" % [anim_name, keys.size(), float(keys[-1].t)])
		_clear_report(anim_name)
	if vis.set_weapon(&"prop_sword"):
		_measure_blade()
	for section in cfg.get_sections():
		if not String(section).begins_with("clip_"):
			continue
		var clip_name := String(section).substr(5)
		if cfg.has_section_key(section, "reverse_of"):
			lib.add_animation(StringName(clip_name), _reversed_clip(lib, String(cfg.get_value(section, "reverse_of"))))
			print("[bake] %s: %s from its end" % [clip_name, cfg.get_value(section, "reverse_of")])
			continue
		_baking = clip_name
		if vis.set_weapon(StringName(cfg.get_value(section, "weapon", "prop_sword"))):
			_measure_blade()
		lib.add_animation(StringName(clip_name), _bake_clip(cfg, section))
		_clear_report(clip_name)
	if "--check-only" in OS.get_cmdline_user_args():
		# read the file itself: the game holds an edited copy (in-place clips) in the resource cache
		var saved := ResourceLoader.load(out, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as AnimationLibrary
		var stale := _differences(saved, lib)
		for line in stale:
			print("[bake] STALE ", line)
		print("[bake] check: %s %s" % [out, "is out of date: run --bake-moves" if stale else "matches the config"])
		get_tree().quit(1 if stale else 0)
		return
	var err := ResourceSaver.save(lib, out)
	print("[bake] wrote %s (%s)" % [out, error_string(err)])
	get_tree().quit(0 if err == OK else 1)


static func _arg_value(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


## Loads shared.cfg ([settings] + shared clips) and every per-class move file in `dir_path`
## into one ConfigFile in the deterministic order listed by [settings] files.
func _load_moves(dir_path: String) -> ConfigFile:
	var shared_path := dir_path.path_join(SHARED_FILE)
	var shared := ConfigFile.new()
	if shared.load(shared_path) != OK:
		push_error("[bake] cannot read %s" % shared_path)
		return null
	var files: Array = []
	for f in shared.get_value("settings", "files", DEFAULT_FILES):
		var name := String(f)
		if not files.has(name):
			files.append(name)
	# Catch any extra *.cfg dropped into the folder so nothing is silently ignored.
	var dir := DirAccess.open(dir_path)
	if dir:
		var extras: Array[String] = []
		dir.list_dir_begin()
		var entry := dir.get_next()
		while entry != "":
			if not dir.current_is_dir() and entry.ends_with(".cfg") and not files.has(entry):
				extras.append(entry)
			entry = dir.get_next()
		dir.list_dir_end()
		extras.sort()
		for extra in extras:
			push_warning("[bake] %s is not listed in %s [settings] files; appending" % [extra, SHARED_FILE])
			files.append(extra)
	var merged := ConfigFile.new()
	var seen := {}
	for filename in files:
		var path := dir_path.path_join(String(filename))
		var part := shared if path == shared_path else ConfigFile.new()
		if part != shared and part.load(path) != OK:
			push_error("[bake] cannot read %s" % path)
			return null
		for section in part.get_sections():
			if section == "settings" and path != shared_path:
				push_error("[bake] unexpected [settings] in %s (only %s may define it)" % [path, SHARED_FILE])
				return null
			if seen.has(section):
				push_error("[bake] duplicate section [%s] in %s (already in %s)" % [section, path, seen[section]])
				return null
			seen[section] = path
			for key in part.get_section_keys(section):
				merged.set_value(section, key, part.get_value(section, key))
	return merged


## How the saved library differs from a fresh bake, one line per clip; empty when they match.
## The tolerance allows for float rounding between machines, not for a changed key.
const SAME_WITHIN := 0.001


func _differences(saved: AnimationLibrary, baked: AnimationLibrary) -> PackedStringArray:
	var out := PackedStringArray()
	if saved == null:
		return PackedStringArray(["the saved library does not load"])
	for name in saved.get_animation_list():
		if not baked.has_animation(name):
			out.append("%s: no longer in the config" % name)
	for name in baked.get_animation_list():
		if not saved.has_animation(name):
			out.append("%s: missing" % name)
			continue
		var a := saved.get_animation(name)
		var b := baked.get_animation(name)
		if a.get_track_count() != b.get_track_count() or absf(a.length - b.length) > SAME_WITHIN:
			out.append("%s: length or tracks" % name)
			continue
		for t in a.get_track_count():
			if not _same_track(a, b, t):
				out.append("%s: %s" % [name, a.track_get_path(t)])
				break
	return out


func _same_track(a: Animation, b: Animation, t: int) -> bool:
	if a.track_get_path(t) != b.track_get_path(t) or a.track_get_key_count(t) != b.track_get_key_count(t):
		return false
	for k in a.track_get_key_count(t):
		var p: Variant = a.track_get_key_value(t, k)
		var q: Variant = b.track_get_key_value(t, k)
		if absf(a.track_get_key_time(t, k) - b.track_get_key_time(t, k)) > SAME_WITHIN:
			return false
		var size := 4 if p is Quaternion else 3
		var turn := -1.0 if p is Quaternion and (p as Quaternion).dot(q) < 0.0 else 1.0
		for i in size:
			if absf(p[i] - turn * q[i]) > SAME_WITHIN:
				return false
	return true


# ================================================================ base pose
func _capture_base(clip_name: String, t: float) -> void:
	ap.active = true
	ap.play(clip_name, 0.0)
	ap.speed_scale = 0.0
	ap.seek(t, true)
	await get_tree().process_frame
	for i in sk.get_bone_count():
		base_rot[i] = sk.get_bone_pose_rotation(i)
		base_pos[i] = sk.get_bone_pose_position(i)
	ap.stop()
	ap.active = false
	_reset()
	for f in ["LeftFoot", "RightFoot"]:
		var g := sk.get_bone_global_pose(bone[f])
		foot_base[f] = [g.origin, g.basis.orthonormalized()]
	# track paths of the model's own clips, e.g. "Armature/Skeleton3D:"
	var a := ap.get_animation(clip_name)
	for k in a.get_track_count():
		var p := String(a.track_get_path(k))
		if p.ends_with(":Hips"):
			_track_prefix = p.substr(0, p.length() - 4)
			break


func _reset() -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, base_rot[i])
		sk.set_bone_pose_position(i, base_pos[i])


func _measure_props() -> void:
	_measure_blade()
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	# shield: centre, and the face normal = its thinnest axis, pointing away from the chest
	var lh: int = bone["LeftHand"]
	var sh := vis._shield_holder
	shield_c_h = sh.transform * vis._shield_center_local
	var sbox := vis._local_aabb(sh, sh)
	var sext := [sbox.size.x, sbox.size.y, sbox.size.z]
	var thin := 0
	for k in 3:
		if sext[k] < sext[thin]:
			thin = k
	shield_n_h = (sh.transform.basis * (axes[thin] as Vector3)).normalized()
	var lg := sk.get_bone_global_pose(lh)
	var chest := sk.get_bone_global_pose(bone["Spine02"]).origin
	if (lg.basis.orthonormalized() * shield_n_h).dot(lg * shield_c_h - chest) < 0.0:
		shield_n_h = -shield_n_h
	# the left hand's own "along the arm" axis (hand space)
	var lf := sk.get_bone_global_pose(bone["LeftForeArm"]).origin
	larm_h = (lg.basis.orthonormalized().inverse() * (lg.origin - lf)).normalized()


## The weapon in use: its blade line and cutting edge in hand space (pose independent).
func _measure_blade() -> void:
	var holder := vis.weapon_holder
	var b0 := holder.transform * vis.blade_base_local
	var b1 := holder.transform * vis.blade_tip_local
	blade_h = (b1 - b0).normalized()
	grip_h = b0
	# cutting edge: the sword mesh's second-longest axis
	var box := vis._local_aabb(vis.weapon_prop, holder)
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var ext := [box.size.x, box.size.y, box.size.z]
	var order := [0, 1, 2]
	order.sort_custom(func(p: int, q: int) -> bool: return ext[p] > ext[q])
	var e := holder.transform.basis * (axes[order[1]] as Vector3)
	edge_h = (e - blade_h * e.dot(blade_h)).normalized()


func _fill_base() -> void:
	var rg := sk.get_bone_global_pose(bone["RightHand"])
	var lg := sk.get_bone_global_pose(bone["LeftHand"])
	base.hand = _to_actor(rg.origin)
	base.blade = _dir_to_actor(rg.basis.orthonormalized() * blade_h)
	base.edge = _dir_to_actor(rg.basis.orthonormalized() * edge_h)
	base.shield = _to_actor(lg * shield_c_h)
	base.face = _dir_to_actor(lg.basis.orthonormalized() * shield_n_h)
	base.elbow = _dir_to_actor(sk.get_bone_global_pose(bone["RightForeArm"]).origin - sk.get_bone_global_pose(bone["RightArm"]).origin)
	base.lelbow = _dir_to_actor(sk.get_bone_global_pose(bone["LeftForeArm"]).origin - sk.get_bone_global_pose(bone["LeftArm"]).origin)


func _probe() -> void:
	print("[probe] actor space: x right, y up, z forward (m)")
	for n in ["Hips", "Spine", "Spine01", "Spine02", "neck", "Head", "head_end", "headfront",
			"RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
			"RightUpLeg", "RightLeg", "RightFoot", "LeftUpLeg", "LeftLeg", "LeftFoot"]:
		print("[probe] %-13s %s" % [n, _v(_to_actor(sk.get_bone_global_pose(bone[n]).origin))])
	var s := _to_actor(sk.get_bone_global_pose(bone["RightArm"]).origin)
	var el := _to_actor(sk.get_bone_global_pose(bone["RightForeArm"]).origin)
	var w := _to_actor(sk.get_bone_global_pose(bone["RightHand"]).origin)
	print("[probe] right arm: upper %.3f forearm %.3f reach %.3f" % [s.distance_to(el), el.distance_to(w), s.distance_to(el) + el.distance_to(w)])
	var bw := vis.blade_world()
	print("[probe] blade %s -> %s (length %.2f)" % [_v(_to_actor_w(bw[0])), _v(_to_actor_w(bw[1])), bw[0].distance_to(bw[1])])
	for k in base:
		print("[probe] base %-7s %s" % [k, _v(base[k])])


static func _v(v: Vector3) -> String:
	return "(%+.3f, %+.3f, %+.3f)" % [v.x, v.y, v.z]


# ================================================================ spaces
func _to_actor_w(w: Vector3) -> Vector3:
	return Vector3(w.x, w.y, -w.z)


func _to_actor(p_sk: Vector3) -> Vector3:
	return _to_actor_w(sk.global_transform * p_sk)


func _dir_to_actor(d_sk: Vector3) -> Vector3:
	return _to_actor_w(sk.global_transform.basis * d_sk).normalized()


func _to_sk(a: Vector3) -> Vector3:
	return sk.global_transform.affine_inverse() * Vector3(a.x, a.y, -a.z)


func _dir_to_sk(a: Vector3) -> Vector3:
	return (sk.global_transform.basis.inverse() * Vector3(a.x, a.y, -a.z)).normalized()


# ================================================================ bone helpers
func _g(i: int) -> Transform3D:
	return sk.get_bone_global_pose(i)


func _set_global_basis(i: int, gb: Basis) -> void:
	var p := sk.get_bone_parent(i)
	var pb := _g(p).basis.orthonormalized() if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * gb.orthonormalized()).get_rotation_quaternion())


func _rot_global(i: int, q: Quaternion) -> void:
	_set_global_basis(i, Basis(q) * _g(i).basis.orthonormalized())


## Turns bone i (about its own origin) so its child bone's origin moves onto `target`.
func _aim(i: int, child: int, target: Vector3) -> void:
	var o := _g(i).origin
	var a := (_g(child).origin - o).normalized()
	var b := (target - o).normalized()
	if a.dot(b) > 0.99999:
		return
	if a.dot(b) < -0.9999:
		var perp := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
		_rot_global(i, Quaternion(perp, PI))
		return
	_rot_global(i, Quaternion(a, b))


## Two-bone IK: upper -> mid -> end reaches `target`; the mid joint bends toward `pole`.
## soft: past SOFT_REACH of the arm's length the hand nears full reach smoothly instead of
## stopping at it, so the elbow doesn't snap straight in a frame (the shield arm at the hip)
const SOFT_REACH := 0.85
func _ik(upper: int, mid: int, end: int, target: Vector3, pole: Vector3, soft := false) -> void:
	var a := _g(upper).origin
	var la := (_g(mid).origin - a).length()
	var lb := (_g(end).origin - _g(mid).origin).length()
	var to := target - a
	var d := to.length()
	var d0 := (la + lb) * SOFT_REACH
	if soft and d > d0:
		var span := la + lb - 0.001 - d0
		d = d0 + span * (1.0 - exp(-(d - d0) / span))
	d = clampf(d, absf(la - lb) + 0.002, la + lb - 0.001)
	var dir := to.normalized()
	var x := (la * la - lb * lb + d * d) / (2.0 * d)
	var h := sqrt(maxf(la * la - x * x, 0.0))
	var pp := pole - dir * pole.dot(dir)
	if pp.length() < 0.001:
		pp = Vector3.UP - dir * dir.y
	var mid_pos := a + dir * x + pp.normalized() * h
	_aim(upper, mid, mid_pos)
	_aim(mid, end, a + dir * d)


static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var z := x.cross(b).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


## Global basis for a bone that makes its local axes la / lb point along wa / wb.
static func _basis_for(la: Vector3, lb: Vector3, wa: Vector3, wb: Vector3) -> Basis:
	return _frame(wa, wb) * _frame(la, lb).inverse()


## Takes out the forearm's roll about its own length, measured from its rest pose (keeps
## where it points). The IK aims it by the shortest turn from the base pose, where the
## shield forearm points up at the ear: pointed down at the hip that turn is ill-defined
## and its roll jumped frame to frame. _share_twist then sets the roll from the hand.
func _untwist(fore: int, hand: int) -> void:
	var q := sk.get_bone_pose_rotation(fore)
	var rq := sk.get_bone_rest(fore).basis.get_rotation_quaternion()
	var d := rq.inverse() * q
	var c := sk.get_bone_pose_position(hand).normalized()  # along the forearm, its own space
	var tw := Quaternion(c.x * Vector3(d.x, d.y, d.z).dot(c), c.y * Vector3(d.x, d.y, d.z).dot(c),
			c.z * Vector3(d.x, d.y, d.z).dot(c), d.w)
	if tw.length_squared() < 0.000001:
		return
	sk.set_bone_pose_rotation(fore, q * tw.normalized().inverse())


## Gives half of the hand's roll about the forearm to the forearm (keeps the hand's pose).
## The roll is unwrapped against the frame before (_last_roll), so a roll passing half a
## turn doesn't flip the forearm (and the hand back) by half a turn in one frame.
func _share_twist(fore: int, hand: int, amount := 0.5) -> void:
	var q := sk.get_bone_pose_rotation(hand)
	var t := sk.get_bone_pose_position(hand).normalized()  # forearm -> hand, forearm space
	# measure the roll from the hand's rest pose: the raw rotation is near half a turn for
	# some grips, where its twist about the forearm is ill-defined and jumps frame to frame
	var d := q * sk.get_bone_rest(hand).basis.get_rotation_quaternion().inverse()
	var along := Vector3(d.x, d.y, d.z).dot(t)
	if absf(along) < 0.00001 and absf(d.w) < 0.00001:
		return
	var roll := 2.0 * atan2(along, d.w)
	# (the first frame unwraps against no roll: 2*atan2 spans a full turn either way, and
	# -240 deg there instead of +120 gave the forearm an extra half turn)
	var prev: float = _last_roll.get(fore, 0.0)
	roll += TAU * round((prev - roll) / TAU)
	_last_roll[fore] = roll
	var half := Quaternion(t, roll * amount)
	sk.set_bone_pose_rotation(fore, sk.get_bone_pose_rotation(fore) * half)
	sk.set_bone_pose_rotation(hand, half.inverse() * q)


# ================================================================ solving one pose
func _pose(p: Dictionary) -> void:
	_reset()
	var up := _dir_to_sk(Vector3.UP)
	var right := _dir_to_sk(Vector3.RIGHT)
	var hips: int = bone["Hips"]
	# hips: lower / step forward (pose position is in skeleton space for the root bone)
	var delta := sk.global_transform.basis.inverse() * Vector3(0, -float(p.get("drop", 0.0)), -float(p.get("step", 0.0)))
	sk.set_bone_pose_position(hips, base_pos[hips] + delta)
	# upper body turn and lean
	var tw := deg_to_rad(float(p.get("twist", 0.0)))
	var lean := deg_to_rad(float(p.get("lean", 0.0)))
	_rot_global(hips, Quaternion(up, tw * 0.2))
	for pair in [["Spine", 0.25, 0.4], ["Spine01", 0.3, 0.3], ["Spine02", 0.25, 0.3]]:
		_rot_global(bone[pair[0]], Quaternion(up, tw * float(pair[1])))
		_rot_global(bone[pair[0]], Quaternion(right, -lean * float(pair[2])))
	# the big chibi head keeps looking ahead
	var head_turn := -tw * 0.75 + deg_to_rad(float(p.get("head", 0.0)))
	_rot_global(bone["neck"], Quaternion(up, head_turn * 0.4))
	_rot_global(bone["Head"], Quaternion(up, head_turn * 0.6))
	_rot_global(bone["Head"], Quaternion(right, lean * 0.5))
	# legs keep the feet where they stand
	for side in [["Left", "lfoot"], ["Right", "rfoot"]]:
		var fb: Array = foot_base[side[0] + "Foot"]
		var off: Vector3 = p.get(side[1], Vector3.ZERO)
		var tgt: Vector3 = fb[0] + sk.global_transform.basis.inverse() * Vector3(off.x, off.y, -off.z)
		var knee_hint := _dir_to_sk(Vector3(0.15 if side[0] == "Right" else -0.15, 0.0, 1.0))
		_ik(bone[side[0] + "UpLeg"], bone[side[0] + "Leg"], bone[side[0] + "Foot"], tgt, knee_hint)
		_set_global_basis(bone[side[0] + "Foot"], fb[1])
	# right arm: grip position, blade and edge direction
	var rhand: int = bone["RightHand"]
	var wb := _dir_to_sk(p.blade)
	var we := _dir_to_sk(p.edge)
	var best := Basis()
	var best_ang := INF
	var best_s := 1.0
	# a two-edged blade can be held either way round. Within a clip keep the first frame's
	# grip (the keys' edges are already kept on one side, so the hand turns smoothly);
	# swapping grips would turn the hand half a turn in one frame
	var seen: Array = _seen_pose(p) if _grip_sign == 0.0 else []
	if not seen.is_empty():
		_last_roll = (seen[3] as Dictionary).duplicate()
	for s in [1.0, -1.0]:
		var hb := _basis_for(blade_h, edge_h * s, wb, we)
		var ang := 0.0
		if _grip_sign != 0.0:
			ang = 0.0 if s == _grip_sign else INF
		elif not seen.is_empty():  # the grip the earlier clip had in this pose
			ang = (hb.inverse() * (seen[2] as Basis)).get_rotation_quaternion().get_angle()
			ang = minf(ang, TAU - ang)
		else:  # a new pose: the grip with less wrist roll
			_ik(bone["RightArm"], bone["RightForeArm"], rhand, _to_sk(p.hand), _dir_to_sk(p.elbow))
			var fb := _g(bone["RightForeArm"]).basis.orthonormalized()
			ang = (fb.inverse() * hb).get_rotation_quaternion().get_angle()
		if ang < best_ang:
			best_ang = ang
			best = hb
			best_s = s
	_grip_sign = best_s
	_ik(bone["RightArm"], bone["RightForeArm"], rhand, _to_sk(p.hand), _dir_to_sk(p.elbow))
	_set_global_basis(rhand, best)
	_share_twist(bone["RightForeArm"], rhand)
	# left arm: shield centre and face direction; the hand runs across the body
	var lhand: int = bone["LeftHand"]
	var wf := _dir_to_sk(p.face)
	var across := _dir_to_sk(p.get("shield_across", SHIELD_ACROSS))
	var lb := _basis_for(shield_n_h, larm_h, wf, across - wf * across.dot(wf))
	if _baking.begins_with("twin_"):
		# In these sections face and shield_across drive blade and edge on the second sword.
		lb = _basis_for(blade_h, edge_h, wf, across)
	var hand_target := _to_sk(p.lhand) if p.has("lhand") else _to_sk(p.shield) - lb * shield_c_h
	_ik(bone["LeftArm"], bone["LeftForeArm"], lhand, hand_target, _dir_to_sk(p.lelbow), true)
	_untwist(bone["LeftForeArm"], lhand)
	_set_global_basis(lhand, lb)
	_share_twist(bone["LeftForeArm"], lhand)
	# World-up lift and an unwrapped turn on the solved body preserve the hand targets.
	var yaw := deg_to_rad(float(p.get("yaw", 0.0)))
	if not is_zero_approx(yaw):
		_rot_global(hips, Quaternion(up, yaw))
	var rise := float(p.get("lift", 0.0))
	if rise != 0.0:
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + sk.global_basis.inverse() * Vector3.UP * rise)
	if _recording:
		_memo.append([p.hand, (p.blade as Vector3).normalized(), best, _last_roll.duplicate()])


## The frame of an earlier clip with this grip position and blade direction, or [].
func _seen_pose(p: Dictionary) -> Array:
	for m: Array in _memo:
		if (m[0] as Vector3).distance_to(p.hand) < 0.005 and (m[1] as Vector3).dot((p.blade as Vector3).normalized()) > 0.9998:
			return m
	return []


# ================================================================ keys -> animation
func _resolve(keys: Array) -> Array:
	var out := []
	var prev := {}
	for k in keys.size():
		var src: Dictionary = keys[k]
		var r := {}
		for f in ["hand", "blade", "edge", "elbow", "shield", "face", "lelbow", "drop", "step", "twist", "lean", "head", "yaw", "lift",
				"lfoot", "rfoot", "shield_across", "lhand"]:
			var v: Variant = src.get(f, null)
			if typeof(v) == TYPE_STRING and v == "base":
				v = base.get(f, null)
			elif typeof(v) == TYPE_STRING and v == "idle":
				v = rest.get(f, base.get(f, null))
			if v == null and k == 0 and _resting:
				v = rest.get(f, null)
			if v == null:
				v = prev.get(f, base.get(f, null))
			if v == null:
				# body offsets the base pose doesn't have are zero there; without this the
				# first key lacked them and they jumped in at the second key (a pop)
				if f in ["drop", "step", "twist", "lean", "head", "yaw", "lift"]:
					v = 0.0
				elif f in ["lfoot", "rfoot"]:
					v = Vector3.ZERO
				elif f == "shield_across":
					v = SHIELD_ACROSS
			if v != null:
				r[f] = v
		# a two-edged blade: an edge and its opposite are the same grip, so take the one that
		# turns the hand least from the key before (else the hand spins the long way round;
		# comparing the edges alone missed that when the blade turns a lot between keys)
		if _fixed_grip == 0.0 and r.has("edge") and prev.has("edge") and r.has("blade") and prev.has("blade"):
			var was := _frame(prev.blade, prev.edge)
			var keep := (was.inverse() * _frame(r.blade, r.edge)).get_rotation_quaternion().get_angle()
			var flip := (was.inverse() * _frame(r.blade, -(r.edge as Vector3))).get_rotation_quaternion().get_angle()
			if minf(flip, TAU - flip) < minf(keep, TAU - keep):
				r.edge = -(r.edge as Vector3)
		r.t = float(src.t)
		r.ease = String(src.get("ease", "inout"))
		out.append(r)
		prev = r
	_fill_between(keys, out)
	return out


## A key that leaves a field out takes it on the straight way between the keys before and
## after that set it, at its own time. (Holding the value before made the field wait and
## then cover the whole way in the last segment: the shield crossed from the hip to the
## front tuck in 30 ms.) Blade and edge are always held: they go with the grip.
func _fill_between(src: Array, out: Array) -> void:
	for f in ["hand", "elbow", "shield", "face", "lelbow", "drop", "step", "twist", "lean", "head", "yaw", "lift",
			"lfoot", "rfoot", "shield_across", "lhand"]:
		var i := 0
		for k in range(1, out.size()):
			if (src[k] as Dictionary).has(f):
				i = k
				continue
			var j := k + 1
			while j < out.size() and not (src[j] as Dictionary).has(f):
				j += 1
			if j >= out.size() or not out[i].has(f) or not out[j].has(f):
				continue
			var u := (float(out[k].t) - float(out[i].t)) / maxf(float(out[j].t) - float(out[i].t), 0.0001)
			var a: Variant = out[i][f]
			var b: Variant = out[j][f]
			if f in ["elbow", "face", "lelbow", "shield_across"]:
				out[k][f] = (a as Vector3).normalized().slerp((b as Vector3).normalized(), u)
			elif typeof(a) == TYPE_VECTOR3:
				out[k][f] = (a as Vector3).lerp(b as Vector3, u)
			else:
				out[k][f] = lerpf(float(a), float(b), u)


static func _ease(u: float, kind: String) -> float:
	match kind:
		"in":
			return u * u
		"out":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"linear":
			return u
	return u * u * (3.0 - 2.0 * u)


func _sample(keys: Array, t: float) -> Dictionary:
	var n := keys.size()
	var i := 0
	while i < n - 2 and t > float(keys[i + 1].t):
		i += 1
	var k0: Dictionary = keys[i]
	var k1: Dictionary = keys[mini(i + 1, n - 1)]
	var span := maxf(float(k1.t) - float(k0.t), 0.0001)
	var u := _ease(clampf((t - float(k0.t)) / span, 0.0, 1.0), k1.ease)
	var km: Dictionary = keys[maxi(i - 1, 0)]
	var k2: Dictionary = keys[mini(i + 2, n - 1)]
	var out := {}
	var fields := k0.keys()
	for f in k1:
		if not fields.has(f):
			fields.append(f)
	for f in fields:
		if f == "t" or f == "ease":
			continue
		var a: Variant = k0.get(f, k1[f])
		var b: Variant = k1.get(f, a)
		if f in ["hand", "shield", "lfoot", "rfoot", "lhand"]:
			# smooth path through the keys (Catmull-Rom), so arcs stay arcs
			out[f] = _catmull(km.get(f, a), a, b, k2.get(f, b), u)
		elif f in ["blade", "edge", "face", "elbow", "lelbow", "shield_across"]:
			out[f] = (a as Vector3).slerp(b as Vector3, u).normalized()
		else:
			out[f] = lerpf(float(a), float(b), u)
	return out


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)


var _last_blade := Vector3.ZERO
var _baking := ""
var _last_t := -1.0
## closest gaps of the move being baked: key -> [gap m, clip time]
var _clear := {}
const TORSO_R := 0.10
const SHIELD_GAP := 0.05  # the blade (or forearm) closer than this to the shield disc = through it


func _clear_min(k: String, d: float, t: float) -> void:
	if not _clear.has(k) or d < float(_clear[k][0]):
		_clear[k] = [d, t]


## Clearance of the posed frame at clip time t (world space; the hero stands at the origin).
func _check_clear(t: float) -> void:
	var bw := vis.blade_world()
	var sd := vis.shield_disc() if not _baking.begins_with("twin_") and _baking != "bare_dash" else []
	var xf := sk.global_transform
	var grip := xf * _g(bone["RightHand"]).origin
	var fore := xf * _g(bone["RightForeArm"]).origin
	var ha := xf * _g(bone["Head"]).origin
	var hb := xf * _g(bone["head_end"]).origin
	var hc := ha.lerp(hb, 0.5)
	var hr := ha.distance_to(hb) * 0.5
	var hips := xf * _g(bone["Hips"]).origin
	var chest := xf * _g(bone["Spine"]).origin
	if _baking.begins_with("twin_"):
		var holder := vis.weapon_holder.transform
		holder.basis = holder.basis.scaled(Vector3.ONE * 0.8)
		for side in ["LeftHand","RightHand"]:
			if side == "LeftHand": holder.origin.x = 0.0342 / absf(xf.basis.get_scale().x)
			else: holder.origin = vis.weapon_holder.transform.origin
			var tx := xf * _g(bone[side]) * holder
			var a := tx * vis.blade_base_local
			var b := tx * vis.blade_tip_local
			_clear_min(side+"-face",Hitbox.seg_seg_dist(a,b,hc,hc)-hr,t)
			_clear_min("tip-floor",b.y,t)
		return
	if vis.weapon_section == &"prop_pike":
		_check_butt(t)
	if bw.size() == 2:
		_clear_min("blade-head", Hitbox.seg_seg_dist(bw[0], bw[1], hc, hc) - hr, t)
		_clear_min("blade-body", Hitbox.seg_seg_dist(bw[0], bw[1], hips, chest) - TORSO_R, t)
		if not sd.is_empty():
			# the whole sword, from the grip to the tip
			_clear_min("sword-shield", float(Hitbox.seg_disc(grip, bw[1], sd[0], sd[1], sd[2])[0]), t)
	if not sd.is_empty():
		_clear_min("arm-shield", float(Hitbox.seg_disc(fore, grip, sd[0], sd[1], sd[2])[0]), t)
		_clear_min("shield-head", Hitbox.point_disc_dist(hc, sd[0], sd[1], sd[2]) - hr, t)
		_clear_min("shield-body", Hitbox.seg_seg_dist(sd[0], sd[0], hips, chest) - TORSO_R, t)


## The pike's rear shaft (grip to butt end) against the body as it is skinned in this pose:
## every frame, the triangles it cuts through (the fist and forearm that hold it left out).
## A capsule around the legs would miss the coat.
var _body := []  # [vertices, indices, per vertex [bone, weight]...] per skinned mesh, once


func _load_body() -> void:
	for mi: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		var binds := []
		for b in mi.skin.get_bind_count():
			var idx := mi.skin.get_bind_bone(b)
			if idx < 0:
				idx = sk.find_bone(mi.skin.get_bind_name(b))
			binds.append([idx, mi.skin.get_bind_pose(b)])
		for surface in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			_body.append([verts, arr[Mesh.ARRAY_INDEX], arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], binds])


func _check_butt(t: float) -> void:
	if _body.is_empty():
		_load_body()
	var holder := vis.weapon_holder
	var axis := (vis.blade_tip_local - vis.blade_base_local).normalized()
	var box := vis._local_aabb(vis.weapon_prop, holder)
	var back := 0.0
	for i in 8:
		back = minf(back, (box.get_endpoint(i) - vis.blade_base_local).dot(axis))
	var hand := _g(bone["RightHand"])
	var butt: Vector3 = hand * holder.transform * (vis.blade_base_local + axis * back)
	# start a hand's width behind the grip (skeleton space)
	var near := hand.origin.move_toward(butt, 0.07 / absf(sk.global_basis.get_scale().x))
	var skip := [bone["RightHand"], bone["RightForeArm"]]
	var cuts := 0
	for m: Array in _body:
		var verts: PackedVector3Array = m[0]
		var index: PackedInt32Array = m[1]
		var bones_of: PackedInt32Array = m[2]
		var weights: PackedFloat32Array = m[3]
		var binds: Array = m[4]
		var per := bones_of.size() / verts.size()
		var mats := []
		for b: Array in binds:
			mats.append(sk.get_bone_global_pose(b[0]) * (b[1] as Transform3D))
		var posed := PackedVector3Array()
		posed.resize(verts.size())
		var held := PackedByteArray()
		held.resize(verts.size())
		for v in verts.size():
			var p := Vector3.ZERO
			var mine := 0.0
			for k in per:
				var w := weights[v * per + k]
				if w > 0.0:
					var b := bones_of[v * per + k]
					p += (mats[b] as Transform3D) * verts[v] * w
					if (binds[b] as Array)[0] in skip:
						mine += w
			posed[v] = p
			held[v] = 1 if mine > 0.4 else 0
		for f in range(0, index.size(), 3):
			var a := index[f]
			var b := index[f + 1]
			var d := index[f + 2]
			if held[a] or held[b] or held[d]:
				continue
			if Geometry3D.segment_intersects_triangle(near, butt, posed[a], posed[b], posed[d]) != null:
				cuts += 1
	_clear_min("butt-body cuts", -float(cuts), t)


func _clear_report(anim_name: String) -> void:
	var parts := []
	for k in ["butt-body cuts", "LeftHand-face","RightHand-face","tip-floor","sword-shield", "arm-shield", "blade-head", "blade-body", "shield-head", "shield-body",
			"lefthand-head", "righthand-head", "buckler-head", "shield-disc-head"]:
		if _clear.has(k):
			parts.append("%s %+.3f@%.3f" % [k, _clear[k][0], _clear[k][1]])
	print("[bake] clear %s: %s" % [anim_name, "  ".join(parts)])
	if _clear.has("butt-body cuts") and float(_clear["butt-body cuts"][0]) < 0.0:
		print("[bake] WARNING %s: the pike's rear shaft cuts %d body triangles at t%.3f" % [anim_name, -int(_clear["butt-body cuts"][0]), _clear["butt-body cuts"][1]])
	for k in ["sword-shield", "arm-shield"]:
		if _clear.has(k) and float(_clear[k][0]) < SHIELD_GAP:
			print("[bake] WARNING %s: %s gap %.3f m at t%.3f (under %.2f)" % [anim_name, k, _clear[k][0], _clear[k][1], SHIELD_GAP])
	_clear = {}


var _last_arm := {}  # bone -> local rotation of the frame before


## Bake-time check: no arm joint turns more than JOINT_JUMP_DEG between two frames (a
## grip swap or an IK flip shows as a pop, and the clip's 120 Hz playback swings wildly
## between the two keys).
const JOINT_JUMP_DEG := 30.0
func _check_joints(t: float) -> void:
	for n in ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]:
		var q := sk.get_bone_pose_rotation(bone[n])
		if _last_arm.has(n) and t > 0.0:
			var ang := rad_to_deg((_last_arm[n] as Quaternion).angle_to(q))
			if ang > JOINT_JUMP_DEG:
				print("[bake] WARNING %s: %s turns %.0f deg in one frame at t%.3f" % [_baking, n, ang, t])
		_last_arm[n] = q


## Bake-time check: the blade must not swing faster than a real cut can (a flip between
## two frames means two keys ask for nearly opposite directions: add a key between).
func _check_flip(t: float) -> void:
	var bw := vis.blade_world()
	if bw.size() != 2:
		return
	var d := (_to_actor_w(bw[1]) - _to_actor_w(bw[0])).normalized()
	if t > 0.0 and _last_t >= 0.0 and _last_blade != Vector3.ZERO:
		var ang := rad_to_deg(d.angle_to(_last_blade))
		if ang > 70.0:
			push_warning("[bake] %s: blade turns %.0f deg in one frame at t%.3f" % [_baking, ang, t])
			print("[bake] WARNING %s: blade turns %.0f deg in one frame at t%.3f" % [_baking, ang, t])
	_last_blade = d
	_last_t = t


## Prints, for every key, what was asked and what the solved pose really gives.
func _verify(name: String, keys: Array) -> void:
	for k in keys:
		_pose(_sample(keys, float(k.t)))
		var bw := vis.blade_world()
		var got_blade := (_to_actor_w(bw[1]) - _to_actor_w(bw[0])).normalized()
		var got_hand := _to_actor(_g(bone["RightHand"]).origin)
		var lg := _g(bone["LeftHand"])
		var got_sh := _to_actor(lg * shield_c_h)
		var got_face := _dir_to_actor(lg.basis.orthonormalized() * shield_n_h)
		print("[verify] %s t%.3f hand %s (want %s)  blade %s (want %s, off %.0f deg)  shield off %.3f m face off %.0f deg" % [
			name, k.t, _v(got_hand), _v(k.hand), _v(got_blade), _v((k.blade as Vector3).normalized()),
			rad_to_deg(got_blade.angle_to(k.blade)), got_sh.distance_to(k.shield), rad_to_deg(got_face.angle_to(k.face))])


## The model's own clip `name`, as imported (a fresh load: the shared one may already have
## this bake merged in under the same name).
func _model_anim(anim_name: String) -> Animation:
	var path: String = AssetConfig.get_value("hero", "model", "")
	var ps := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	var root := ps.instantiate()
	var out: Animation = null
	for n in root.find_children("*", "AnimationPlayer", true, false):
		var p := n as AnimationPlayer
		if p.has_animation(anim_name):
			out = p.get_animation(anim_name).duplicate(true)
	root.free()
	return out


## A gait played from its end, for stepping backward: of an earlier [clip_] here, or of the model's own clip.
## In place first: what it travels would otherwise start at the far end.
func _reversed_clip(lib: AnimationLibrary, of: String) -> Animation:
	var a := lib.get_animation(of).duplicate(true) as Animation if lib.has_animation(of) else _model_anim(of)
	vis._strip_root_motion(a)
	a.loop_mode = Animation.LOOP_LINEAR
	return preload("res://tools/clip_baker.gd")._reversed(a)


const ARM_HELD := ["LeftArm", "LeftForeArm", "LeftHand"]
const SWORD_ARM := ["RightArm", "RightForeArm", "RightHand"]


func _bake_clip(cfg: ConfigFile, section: String) -> Animation:
	if cfg.has_section_key(section, "warp"):
		return _bake_clip_warped(cfg, section)
	var src := _model_anim(String(cfg.get_value(section, "source", "")))
	if src == null:
		push_error("[bake] %s: no source clip" % section)
		return Animation.new()
	# the held arm: the key pose solved once, its local rotations kept
	var arm_key: Variant = cfg.get_value(section, "arm", {})
	if arm_key is String and arm_key == "idle":
		arm_key = {"t": 0.0}  # every field missing: the rest move's first key
	_resting = true
	var k: Dictionary = _resolve([arm_key])[0]
	_resting = false
	_grip_sign = 0.0
	_last_roll = {}
	_pose(k)
	var both := String(cfg.get_value(section, "arms", "left")) == "both"
	var bones_held: Array = ARM_HELD + SWORD_ARM if both else ARM_HELD
	var held := {}
	for n in bones_held:
		held[n] = sk.get_bone_pose_rotation(bone[n])
	var length := src.length
	var bin: Array = cfg.get_value(section, "blend_in", [0.0, 0.0])
	var bout: Array = cfg.get_value(section, "blend_out", [length + 1.0, length + 1.0])
	# source tracks by bone
	var rot_tr := {}
	var pos_tr := -1
	for t in src.get_track_count():
		var bn := String(src.track_get_path(t).get_concatenated_subnames())
		if not bone.has(bn):
			continue
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_tr[bone[bn]] = t
		elif src.track_get_type(t) == Animation.TYPE_POSITION_3D and bn == "Hips":
			pos_tr = t
	var anim := Animation.new()
	anim.length = length
	var tracks := {}
	for i in sk.get_bone_count():
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath(_track_prefix + sk.get_bone_name(i)))
		tracks[i] = tr
	var hips: int = bone["Hips"]
	var out_pos := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(out_pos, NodePath(_track_prefix + "Hips"))
	var before := {}  # the source clip's own closest gaps, for the report
	var frames := int(ceil(length * FPS))
	for f in frames + 1:
		var t := minf(float(f) / FPS, length)
		_reset()
		for i in rot_tr:
			sk.set_bone_pose_rotation(i, src.rotation_track_interpolate(rot_tr[i], t))
		if pos_tr >= 0:
			sk.set_bone_pose_position(hips, src.position_track_interpolate(pos_tr, t))
		var w := _ramp(float(bin[0]), float(bin[1]), t) * (1.0 - _ramp(float(bout[0]), float(bout[1]), t))
		var saved := _clear
		_clear = before
		_check_hands(t)
		before = _clear
		_clear = saved
		for n in bones_held:
			var b: int = bone[n]
			var weight := w
			if cfg.has_section_key(section, "relax"):
				weight *= 1.0 if both and n in ["RightHand","LeftHand"] else (0.85 if n == "LeftHand" else float(cfg.get_value(section, "relax")))
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(held[n], weight))
		_check_hands(t)
		if both:
			_check_clear(t)  # the sword is in the hand for this one
		_check_joints(t)
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], t, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(out_pos, t, sk.get_bone_pose_position(hips))
	_reset()
	var parts := []
	for key in before:
		parts.append("%s %+.3f@%.3f" % [key, before[key][0], before[key][1]])
	print("[bake] %s: from %s (%.2f s), %s held from %.2f s" % [_baking, src.resource_name, length,
			"both arms" if both else "left arm", float(bin[0])])
	print("[bake] clear %s as the model has it: %s" % [_baking, "  ".join(parts)])
	return anim


## [clip_*] with `warp` (pack 35): a model clip retimed onto our own frames.
##   warp      [[t_out, t_source], ...] seconds, monotonic, smooth in between; the last t_out is the length
##   lift      [[t, metres], ...] added to the source's hip height, so a tucked head clears the floor
##   arm_keys  key poses (fields as in a move) for both arms, kept in the shoulders' space
##   over      key poses with "w": 0 = the source body, 1 = this pose (whole body, hips height too)
func _bake_clip_warped(cfg: ConfigFile, section: String) -> Animation:
	var src := _model_anim(String(cfg.get_value(section, "source", "")))
	var warp: Array = cfg.get_value(section, "warp", [])
	var length := float(warp[-1][0])
	var over := _resolve(cfg.get_value(section, "over", []))
	var weights: Array = cfg.get_value(section, "over", []).map(func(k): return float(k.w))
	var arm_raw: Array = cfg.get_value(section, "arm_keys", [])
	var arms := _resolve(arm_raw)
	var grip_before := _fixed_grip
	_fixed_grip = float(cfg.get_value(section, "grip", 0.0))
	_grip_sign = _fixed_grip
	_last_roll = {}
	var held := []
	for k in arms:
		_pose(k)
		var h := {}
		for n in ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]:
			h[bone[n]] = sk.get_bone_pose_rotation(bone[n])
		held.append(h)
	var body := []
	for k in over:
		_pose(k)
		var h := {}
		for i in sk.get_bone_count():
			h[i] = sk.get_bone_pose_rotation(i)
		h[-1] = sk.get_bone_pose_position(bone["Hips"])
		body.append(h)
	var anim := Animation.new()
	anim.length = length
	var tracks := {}
	var from := {}
	var pos_tr := -1
	for t in src.get_track_count():
		var bn := String(src.track_get_path(t).get_concatenated_subnames())
		if bone.has(bn) and src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			from[bone[bn]] = t
		elif bn == "Hips" and src.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos_tr = t
	for i in sk.get_bone_count():
		tracks[i] = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tracks[i], NodePath(_track_prefix + sk.get_bone_name(i)))
	var out_pos := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(out_pos, NodePath(_track_prefix + "Hips"))
	var hips: int = bone["Hips"]
	for f in int(ceil(length * FPS)) + 1:
		var t := minf(f / FPS, length)
		var s := _warp_time(warp, t)
		_reset()
		for i in from:
			sk.set_bone_pose_rotation(i, src.rotation_track_interpolate(from[i], s))
		# in place: the game drives the travel, only the height is kept
		var p := src.position_track_interpolate(pos_tr, s)
		p.x = base_pos[hips].x
		p.z = base_pos[hips].z
		sk.set_bone_pose_position(hips, p)
		var a := _span(arms, t)
		for i in held[0]:
			sk.set_bone_pose_rotation(i, held[a[0]][i].slerp(held[a[1]][i], a[2]))
		var o := _span(over, t)
		var w := lerpf(weights[o[0]], weights[o[1]], o[2])
		for i in sk.get_bone_count():
			var target: Quaternion = body[o[0]][i].slerp(body[o[1]][i], o[2])
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(target, w))
		var up := (sk.global_basis.inverse() * Vector3.UP) * _lift(cfg.get_value(section, "lift", [[0.0, 0.0], [length, 0.0]]), t)
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips).lerp((body[o[0]][-1] as Vector3).lerp(body[o[1]][-1], o[2]), w) + up)
		_check_clear(t)
		_check_joints(t)
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], t, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(out_pos, t, sk.get_bone_pose_position(hips))
	_fixed_grip = grip_before
	_reset()
	return anim


## [from key, to key, eased share] at time t.
func _span(keys: Array, t: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1].t):
		i += 1
	var u := clampf((t - float(keys[i].t)) / maxf(float(keys[i + 1].t) - float(keys[i].t), 0.0001), 0.0, 1.0)
	return [i, i + 1, _ease(u, keys[i + 1].ease)]


## Monotone cubic (Fritsch-Carlson), so the source never runs backwards between two marks.
static func _lift(w: Array, t: float) -> float:
	var i := 0
	while i < w.size() - 2 and t > float(w[i + 1][0]):
		i += 1
	return lerpf(float(w[i][1]), float(w[i + 1][1]), clampf(inverse_lerp(float(w[i][0]), float(w[i + 1][0]), t), 0.0, 1.0))


static func _warp_time(w: Array, t: float) -> float:
	var n := w.size()
	var i := 0
	while i < n - 2 and t > float(w[i + 1][0]):
		i += 1
	var slope := func(k: int) -> float: return (float(w[k + 1][1]) - float(w[k][1])) / (float(w[k + 1][0]) - float(w[k][0]))
	var tangent := func(k: int) -> float:
		if k == 0: return slope.call(0)
		if k == n - 1: return slope.call(n - 2)
		var a: float = slope.call(k - 1)
		var b: float = slope.call(k)
		return 0.0 if a * b <= 0.0 else 2.0 * a * b / (a + b)
	var h := float(w[i + 1][0]) - float(w[i][0])
	var u := clampf((t - float(w[i][0])) / h, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * float(w[i][1]) + (u3 - 2.0 * u2 + u) * h * float(tangent.call(i)) \
			+ (3.0 * u2 - 2.0 * u3) * float(w[i + 1][1]) + (u3 - u2) * h * float(tangent.call(i + 1))


## 0 before `from`, 1 from `to` on, smooth in between (a step at `from` when to <= from).
static func _ramp(from: float, to: float, t: float) -> float:
	if to <= from:
		return 1.0 if t >= from else 0.0
	return smoothstep(from, to, t)


## The hands and the shield against the head, the self-clipping the old QA harness looked for (the sword is on the
## back in a roll, so the blade is not checked): gap > 0 = clear.
func _check_hands(t: float) -> void:
	var xf := sk.global_transform
	var ha := xf * _g(bone["Head"]).origin
	var hb := xf * _g(bone["head_end"]).origin
	var hc := ha.lerp(hb, 0.5)
	var hr := ha.distance_to(hb) * 0.5
	for n in ["LeftHand", "RightHand"]:
		_clear_min(n.to_lower().replace("hand", "") + "hand-head", (xf * _g(bone[n]).origin).distance_to(hc) - hr * 0.75, t)
	var sd := vis.shield_disc()
	if not sd.is_empty():
		_clear_min("buckler-head", (sd[0] as Vector3).distance_to(hc) - hr * 0.8, t)
		_clear_min("shield-disc-head", Hitbox.point_disc_dist(hc, sd[0], sd[1], sd[2]) - hr, t)


func _shield_probe(f: float) -> void:
	var holder := vis._shield_holder
	var xf := sk.global_transform * sk.get_bone_global_pose(vis._shield_bone) * holder.transform
	var low := Vector3.UP * 10.0
	var reach := 0.0
	for mi: MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
		var tx := xf * holder.global_transform.affine_inverse() * mi.global_transform
		for i in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var pt := _to_actor_w(tx * v)
				if pt.y < low.y: low = pt
				reach = maxf(reach,pt.z)
	print("[rim] ",f," ",low," forward ",reach, " center ",_to_actor_w(vis.shield_disc()[0]))

func _bake(raw_keys: Array, raw_feet: Array = [], loop := false, check_rim := false) -> Animation:
	var keys := _resolve(raw_keys)
	var feet := []
	if not raw_feet.is_empty():
		var prev := {"lfoot": Vector3.ZERO, "rfoot": Vector3.ZERO}
		for k: Dictionary in raw_feet:
			var r := {"t": float(k.t), "ease": String(k.get("ease", "inout")),
				"lfoot": k.get("lfoot", prev.lfoot), "rfoot": k.get("rfoot", prev.rfoot)}
			feet.append(r)
			prev = r
	if "--verify" in OS.get_cmdline_user_args():
		_verify(str(raw_keys.size()), keys)
	var length := float(keys[-1].t)
	_grip_sign = _fixed_grip
	_last_arm = {}
	_last_roll = {}
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for i in sk.get_bone_count():
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath(_track_prefix + sk.get_bone_name(i)))
		tracks[i] = tr
	var hips: int = bone["Hips"]
	var pos_tr := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos_tr, NodePath(_track_prefix + "Hips"))
	var frames := int(ceil(length * FPS))
	# Solve the hands at authored beats. Interpolate the resulting joint rotations
	# across fast changes of elbow plane instead of rolling the wrist at a singularity.
	var arm_keys := {}
	if _baking.begins_with("twin_") or _baking.begins_with("knight_jab") or _baking in ["knight_spin","knight_impact","knight_bash"]:
		for key in keys:
			_pose(key)
			for n in ["LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand"]:
				var idx: int = bone[n]
				if not arm_keys.has(idx): arm_keys[idx] = []
				arm_keys[idx].append(sk.get_bone_pose_rotation(idx))
		# The Rush follow-ups' thrust and slash peaks must survive smoothing (brief 07 QA).
		var pinned := {}
		if _baking in ["knight_impact","twin_impact","knight_bash"]:
			for key in keys: pinned[roundi(float(key.t) * FPS)] = true
		for idx in arm_keys:
			var rotations: Array[Quaternion] = []
			var j := 0
			for f in frames + 1:
				var time := minf(f / float(FPS),length)
				while j < keys.size()-2 and time > float(keys[j+1].t): j += 1
				var u := inverse_lerp(float(keys[j].t),float(keys[j+1].t),time)
				rotations.append(arm_keys[idx][j].slerp(arm_keys[idx][j+1],u))
			for pass_id in (12 if _baking in ["twin_rush","twin_impact"] else 6 if _baking in ["twin_cut2","twin_riposte","twin_dodge"] else 3):
				var prior := rotations.duplicate()
				for f in range(1,frames):
					if not pinned.has(f): # keep the authored peak
						rotations[f] = prior[f].slerp(prior[f-1].slerp(prior[f+1],0.5),0.46)
			arm_keys[idx] = rotations
	for f in frames + 1:
		var t := minf(float(f) / FPS, length)
		var p := _sample(keys, t)
		if not feet.is_empty():
			var fp := _sample(feet, t)
			p.lfoot = fp.lfoot
			p.rfoot = fp.rfoot
		_recording = true
		_pose(p)
		_recording = false
		for idx in arm_keys:
			sk.set_bone_pose_rotation(idx, arm_keys[idx][f])
		_check_flip(t)
		_check_joints(t)
		_check_clear(t)
		if check_rim and "--verify" in OS.get_cmdline_user_args() and vis._shield_holder:
			_shield_probe(f)
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], t, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(pos_tr, t, sk.get_bone_pose_position(hips))
	# how far the baked thrusts and slashes fall short of their authored poses
	if _baking in ["knight_impact", "twin_impact", "twin_rush"] and "--verify" in OS.get_cmdline_user_args():
		var worst_hand := 0.0
		var worst_blade := 0.0
		for key: Dictionary in keys:
			for i in tracks:
				sk.set_bone_pose_rotation(i, anim.rotation_track_interpolate(tracks[i], float(key.t)))
			sk.set_bone_pose_position(hips, anim.position_track_interpolate(pos_tr, float(key.t)))
			var bw := vis.blade_world()
			var hand := _to_actor(_g(bone["RightHand"]).origin)
			var off := hand.distance_to(key.hand)
			var turn := rad_to_deg((_to_actor_w(bw[1]) - _to_actor_w(bw[0])).normalized().angle_to((key.blade as Vector3).normalized()))
			worst_hand = maxf(worst_hand, off)
			worst_blade = maxf(worst_blade, turn)
			print("[peak] %s t%.3f reach z %.3f (key %.3f) hand off %.3f m blade off %.0f deg" % [_baking, key.t, hand.z, (key.hand as Vector3).z, off, turn])
		print("[peak] %s worst hand %.3f m, blade %.0f deg" % [_baking, worst_hand, worst_blade])
	# the Aegis rim between the baked frames of its landing hold, as playback draws it
	if _baking == "knight_aegis" and "--verify" in OS.get_cmdline_user_args() and vis._shield_holder:
		for f in range(31, 38):
			for i in tracks:
				sk.set_bone_pose_rotation(i, anim.rotation_track_interpolate(tracks[i], (f + 0.5) / FPS))
			sk.set_bone_pose_position(hips, anim.position_track_interpolate(pos_tr, (f + 0.5) / FPS))
			_shield_probe(f + 0.5)
	_reset()
	return anim
