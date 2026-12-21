extends SceneTree
func get_tree():return self
# Offline mesh audit. Isolated from the game. Twin rig.
class Fixture extends Node3D:
	var _shield_holder:Node3D
	var _shield_center_local:Vector3
	var weapon_holder:Node3D
	var weapon_prop:Node3D
	var blade_base_local:Vector3
	var blade_tip_local:Vector3
	func _local_aabb(prop:Node3D,space:Node3D)->AABB:
		var box:=AABB()
		var first:=true
		for m in prop.find_children("*","MeshInstance3D",true,false):
			var b:AABB=space.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
			box=b if first else box.merge(b)
			first=false
		return box
var vis:=Fixture.new()
var tail:Vector3
var logdata:FileAccess
func _model_anim(n:String)->Animation:
	return ap.get_animation(n)
func _initialize():
	go.call_deferred()
func go():
	root.add_child(vis)
	var model=load("res://hero.glb").instantiate()
	vis.add_child(model)
	model.rotation_degrees.y=180
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	ap=model.find_children("*","AnimationPlayer",true,false)[0]
	for i in sk.get_bone_count():bone[sk.get_bone_name(i)]=i
	var props=ConfigFile.new()
	props.load("res://props.cfg")
	for n in ["sword","buckler"]:
		var sec="prop_"+n
		var holder=Node3D.new()
		vis.add_child(holder)
		var inv=1.0/absf(sk.global_basis.get_scale().x)
		holder.position=props.get_value(sec,"offset_position")*inv
		holder.rotation_degrees=props.get_value(sec,"offset_rotation_deg")
		holder.scale=Vector3.ONE*props.get_value(sec,"size")*inv
		var obj=load("res://"+n+".glb").instantiate()
		holder.add_child(obj)
		var box=vis._local_aabb(obj,holder)
		print(n,box, " inv ",inv)
		if n=="sword":
			vis.weapon_holder=holder
			vis.weapon_prop=obj
			var axis=box.get_longest_axis_index()
			vis.blade_tip_local[axis]=box.end[axis] if absf(box.end[axis])>absf(box.position[axis]) else box.position[axis]
			tail[axis]=box.position[axis] if vis.blade_tip_local[axis]>0 else box.end[axis]
			vis.blade_base_local=vis.blade_tip_local*0.22
			var indices=PackedInt32Array()
			var points=PackedVector3Array()
			for m in obj.find_children("*","MeshInstance3D",true,false):
				for j in m.mesh.get_surface_count():
					var vs:PackedVector3Array=m.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
					for idx in m.mesh.surface_get_arrays(j)[Mesh.ARRAY_INDEX]:indices.append(idx+points.size())
					points.append_array((holder.global_transform.affine_inverse()*m.global_transform)*vs)
			FileAccess.open("res://tri.bin",FileAccess.WRITE).store_buffer(indices.to_byte_array())
			FileAccess.open("res://shape.bin",FileAccess.WRITE).store_buffer(points.to_byte_array())
		else:
			vis._shield_holder=holder
			vis._shield_center_local=box.get_center()
	await _capture_base("idle_stance",0)
	_measure_props()
	_fill_base()
	_load_body()
	var mesh=FileAccess.open("res://mesh.bin",FileAccess.WRITE)
	for m in _body:
		for a in [m[0],m[1],m[2],m[3]]:
			var buf=a.to_byte_array()
			mesh.store_32(buf.size())
			mesh.store_buffer(buf)
		mesh.store_32(m[4].size())
		for b in m[4]:mesh.store_32(b[0])
	mesh.close()
	var names=[]
	for i in sk.get_bone_count():names.append(sk.get_bone_name(i))
	FileAccess.open("res://bones.json",FileAccess.WRITE).store_string(JSON.stringify(names))
	var lib=AnimationLibrary.new()
	logdata=FileAccess.open("res://trial-poses.bin",FileAccess.WRITE)
	var plan=[]
	for arg in OS.get_cmdline_user_args():
		if arg!="":
			var edit=ConfigFile.new()
			if edit.load("res://"+arg+".cfg")!=OK:quit(1);return
			if arg=="duelist":refine(edit)
			for sec in edit.get_sections():
				var anim:Animation
				_baking=sec.substr(5)
				_memo.clear()
				_fixed_grip=edit.get_value(sec,"grip",0)
				if sec.begins_with("clip_"):
					anim=_bake_clip(edit,sec)
				else:
					anim=_bake(edit.get_value(sec,"keys"),edit.get_value(sec,"feet",[]))
				plan.append([arg,_baking,dump(anim)])
				if arg in ["baseline","duelist"]:lib.add_animation(_baking,anim)
	logdata.close()
	if lib.get_animation_list().size()==8:
		assert(ResourceSaver.save(lib,"res://"+"refined.res")==OK)
		var reload=ResourceLoader.load("res://"+"refined.res","",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		print("verified ",reload.get_animation_list())
		logdata=FileAccess.open("res://trial-roundtrip.bin",FileAccess.WRITE)
		for entry in plan:
			var packed=reload.get_animation(entry[1])
			assert(packed.get_track_count()==25)
			assert(packed.track_get_path(0)==lib.get_animation(entry[1]).track_get_path(0))
			dump(packed)
		logdata.close()
	FileAccess.open("res://trial-plan.json",FileAccess.WRITE).store_string(JSON.stringify(plan))
	print(plan.slice(0,14))
	quit()
func dump(anim:Animation):
	var times=[]
	for i in int(ceil(anim.length*120-0.0001))+1:
		var t=minf(i/120.0,anim.length)
		times.append(t)
		_reset()
		for j in anim.get_track_count():
			var bn=String(anim.track_get_path(j).get_concatenated_subnames())
			if not bone.has(bn):continue
			if anim.track_get_type(j)==Animation.TYPE_ROTATION_3D:sk.set_bone_pose_rotation(bone[bn],anim.rotation_track_interpolate(j,t))
			elif bn=="Hips":sk.set_bone_pose_position(bone[bn],anim.position_track_interpolate(j,t))
		var wh=sk.global_transform*sk.get_bone_global_pose(bone["RightHand"])
		var mount=vis.weapon_holder.transform
		mount.basis=mount.basis.scaled(Vector3.ONE*0.8)
		var w=wh*mount
		mount.origin.x=0.0342/absf(sk.global_basis.get_scale().x)
		var lh=sk.global_transform*sk.get_bone_global_pose(bone["LeftHand"])
		var l=lh*mount
		var vals=PackedVector3Array([wh.origin,w*tail,w*vis.blade_tip_local,w.origin,w.basis.x,w.basis.y,w.basis.z,lh.origin,l*tail,l*vis.blade_tip_local,l.origin,l.basis.x,l.basis.y,l.basis.z])
		for bn in ["RightFoot","LeftFoot","RightArm","LeftArm","RightForeArm","LeftForeArm","Hips"]:
			vals.append((sk.global_transform*sk.get_bone_global_pose(bone[bn])).origin)
		for m in _body:
			for b in m[4]:
				var xf=sk.global_transform*sk.get_bone_global_pose(b[0])*b[1]
				vals.append_array(PackedVector3Array([xf.origin,xf.basis.x,xf.basis.y,xf.basis.z]))
		logdata.store_buffer(vals.to_byte_array())
	return [times.size(),anim.length]

var _last_arm={}
const SHIELD_ACROSS := Vector3(1, 0.15, 0)
const FPS := 60.0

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
			var cur=[arr[Mesh.ARRAY_VERTEX],arr[Mesh.ARRAY_NORMAL]]
			for side in ["RightHand","LeftHand"]:
				cur=_curl_one(mi.skin,arr,side,{"palm":-1 if side=="RightHand" else 1},1.0/absf(sk.global_basis.get_scale().x),0.032,cur[0],cur[1])
			var verts: PackedVector3Array = cur[0]
			_body.append([verts, arr[Mesh.ARRAY_INDEX], arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], binds])


const ARM_HELD := ["LeftArm", "LeftForeArm", "LeftHand"]
const SWORD_ARM := ["RightArm", "RightForeArm", "RightHand"]


func _bake_clip(cfg: ConfigFile, section: String) -> Animation:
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
		for n in bones_held:
			var b: int = bone[n]
			var weight := w
			if cfg.has_section_key(section, "relax"):
				weight *= 1.0 if both and n in ["RightHand","LeftHand"] else (0.85 if n == "LeftHand" else float(cfg.get_value(section, "relax")))
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(held[n], weight))
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], t, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(out_pos, t, sk.get_bone_pose_position(hips))
	_reset()
	return anim
static func _ramp(from: float, to: float, t: float) -> float:
	if to <= from:
		return 1.0 if t >= from else 0.0
	return smoothstep(from, to, t)


## The hands and the shield against the head, as qa_run.gd checks them (the sword is on the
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
	if _baking.begins_with("twin_") or _baking.begins_with("knight_jab") or _baking in ["knight_spin","knight_impact"]:
		for key in keys:
			_pose(key)
			for n in ["LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand"]:
				var idx: int = bone[n]
				if not arm_keys.has(idx): arm_keys[idx] = []
				arm_keys[idx].append(sk.get_bone_pose_rotation(idx))
		# The Rush follow-ups' thrust and slash peaks must survive smoothing (brief 07 QA).
		var pinned := {}
		if _baking in ["knight_impact","twin_impact"]:
			for key in keys: pinned[roundi(float(key.t) * FPS)] = true
		for idx in arm_keys:
			var rotations: Array[Quaternion] = []
			var j := 0
			for f in frames + 1:
				var time := minf(f / float(FPS),length)
				while j < keys.size()-2 and time > float(keys[j+1].t): j += 1
				var u := inverse_lerp(float(keys[j].t),float(keys[j+1].t),time)
				rotations.append(arm_keys[idx][j].slerp(arm_keys[idx][j+1],u))
			for pass_id in (12 if _baking in ["twin_rush","twin_impact"] else 6 if _baking in ["twin_cut2","twin_cut3","twin_riposte","twin_dodge"] else 3):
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
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], t, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(pos_tr, t, sk.get_bone_pose_position(hips))
	_reset()
	return anim

func _curl_one(skin: Skin, arr: Array, hand: String, cfg: Dictionary, u: float, r_m: float,
		in_v: PackedVector3Array, in_n: PackedVector3Array) -> Array:
	var out_v := in_v.duplicate()
	var out_n := in_n.duplicate()
	var bone := sk.find_bone(hand)
	var bi := -1
	for b in skin.get_bind_count():
		var bn := skin.get_bind_name(b)
		if (bn != &"" and String(bn) == hand) or (bn == &"" and skin.get_bind_bone(b) == bone):
			bi = b
	if bi < 0 or r_m <= 0.0:
		if bi < 0:
			push_warning("[Visual] hand_curl: no %s in the skin" % hand)
		return [out_v, out_n]
	var bp := skin.get_bind_pose(bi)  # mesh -> bone space
	var back := bp.affine_inverse()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)
	var side := signf(float(cfg.get("palm", -1.0)))
	var knuckle := float(cfg.get("knuckle", 0.055)) * u
	var depth := 0.008 * u  # deeper than this on the palm side: not a finger
	var hw := PackedFloat32Array()  # each vert's weight on the hand bone
	hw.resize(verts.size())
	# the finger plate's middle (along the palm normal): the mean of the finger verts
	var plate := 0.0
	var nf := 0
	for v in verts.size():
		var w := 0.0
		for k in per:
			if bones[v * per + k] == bi:
				w += weights[v * per + k]
		hw[v] = w
		var pv := bp * verts[v]
		if w >= 0.9 and pv.y > knuckle:
			plate += pv.x
			nf += 1
	plate = plate / nf if nf > 0 else 0.0
	var r := r_m * u
	var cx := plate + side * r  # the wrap axis: on the palm side, at the knuckles
	for v in verts.size():
		var w := hw[v]
		if w < 0.5:
			continue
		var p := bp * verts[v]
		var nb := (bp.basis * normals[v]).normalized()
		var h := (p.x - plate) * -side  # + = toward the back of the hand
		var q := p
		var nq := nb
		if p.y > knuckle and h > -depth:
			# wrap: arc length along the finger = angle x radius, thickness kept as radius
			var ang := (p.y - knuckle) / r
			var rr := r + h
			q = Vector3(cx - side * rr * cos(ang), knuckle + rr * sin(ang), p.z)
			nq = Basis(Vector3(0, 0, 1), -ang * side) * nb
		# nothing of the hand inside the grip (the thumb, the palm's edge)
		var d := Vector2(q.x - cx, q.y - knuckle)
		if d.length() < r * 0.9 and d.length() > 0.0001:
			var to := d.normalized() * r * 0.9
			q = Vector3(cx + to.x, knuckle + to.y, q.z)
		var f := clampf((w - 0.5) * 4.0, 0.0, 1.0)
		out_v[v] = verts[v].lerp(back * q, f)
		out_n[v] = normals[v].slerp((back.basis * nq).normalized(), f).normalized()
	print("[Visual] hand_curl %s r %.3f: %d finger verts, plate %.4f m, axis x %.4f y %.4f m" % [hand, r_m, nf,
			plate / u, cx / u, knuckle / u])
	return [out_v, out_n]


func delta_pose(a,t,b,u):
	var gap=0.
	for i in a.get_track_count():
		if a.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			gap=maxf(gap,rad_to_deg(a.rotation_track_interpolate(i,t/60.).angle_to(b.rotation_track_interpolate(i,u/60.))))
	return gap
func refine(cfg):
	var basecfg=ConfigFile.new()
	basecfg.load("res://baseline.cfg")
	var best=1000.
	var chosen=[]
	for strength in [1.,.84,.68,.52,.36,.2,0.]:
		var group=[]
		var anims=[]
		for k in [1,2,3]:
			_baking="twin_cut"+str(k)
			var sec="move_"+_baking
			var poses=cfg.get_value(sec,"keys").duplicate(true)
			var old=basecfg.get_value(sec,"keys")
			for idx in poses.size():
				var change=(k==1 and idx==4) or k==2 or (k==3 and idx==0)
				if change:
					for field in ["face","lhand","twist","step","lean","drop","head"]:
						poses[idx][field]=lerp(old[idx].get(field,0.) if typeof(poses[idx][field])==TYPE_VECTOR3 else float(old[idx].get(field,0.)),poses[idx][field] if typeof(poses[idx][field])==TYPE_VECTOR3 else float(poses[idx][field]),strength)
			group.append(poses)
			_memo.clear()
			_fixed_grip=1
			anims.append(_bake(poses,cfg.get_value(sec,"feet",[])))
		var a=delta_pose(anims[0],16.,anims[1],0.)
		var b=delta_pose(anims[1],15.,anims[2],0.)
		print("Chain test ",strength,"   ",a,"   ",b)
		var score=maxf(a,b)+20.*(1.-strength)
		if score<best:
			best=score
			chosen=group
		if maxf(a,b)<32.:break
	for i in 3:cfg.set_value("move_twin_cut"+str(i+1),"keys",chosen[i])
	cfg.save("res://refined.cfg")