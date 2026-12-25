class_name Rig
extends Node3D
## One figure: its model, its clips, what it wears and holds. It is posed only when tick() is called, so far
## figures can be posed less often. The model's own scale never matters: `tall` is its height in the world.

const P := "res://chars/%s.glb"
## Per model: its height as made, which clips loop, the speed (m/s, at that height) its walk and run fit.
const KINDS := {
	"hero": {"h": 1.2, "moves": true, "marked": true, "walk": 0.57, "run": 1.87, "curl": {"RightHand": [0.055, -1, 0.032, 0.019], "LeftHand": [0.055, 1, 0.032, 0.019]}},
	"shrine_maiden": {"h": 1.18, "moves": true, "idle": "stand", "walk": 0.89, "run": 2.14},
	"monster": {"h": 1.15, "moves": true, "idle": "ready", "walk": 0.55, "run": 1.86},
	"cultist_caster": {"h": 1.15, "moves": true, "idle": "ready", "walk": 0.55, "run": 1.86},
	"cultist_summoner": {"h": 1.15, "moves": true, "idle": "ready", "walk": 0.55, "run": 1.86},
	"bound_shade": {"h": 1.15, "walk": 0.9, "run": 1.8},
	"breaker_crab": {"h": 0.8, "walk": 0.9, "run": 1.4},
	"tide_elite": {"h": 1.5, "walk": 0.9, "run": 1.9},
	"boss_dungeon_1": {"h": 2.2, "walk": 1.1, "run": 2.4},
	"boss_bell_warden": {"h": 2.4, "moves": true, "idle": "ready", "walk_clip": "tread", "walk": 1.6, "run": 3.2},
}
const LOOPS := ["idle", "walk", "run", "ready", "stand", "tread", "glide", "float", "talk", "kneel", "calm", "sprint"]
const LEGS := ["Hips", "UpLeg", "Leg", "Foot", "ToeBase"]

static var _kinds := {}   ## kind -> {scene, clips library, arms library, hand meshes}
static var _pieces := {}  ## a hat, chest or pair of gloves -> [mesh on the body's bones, texture]
static var _mats := {}
static var _line: ShaderMaterial
static var _shadow: ShaderMaterial

var kind := ""
var tall := 1.5
var model: Node3D
var skel: Skeleton3D
var body: MeshInstance3D
var mat: ShaderMaterial
var legs: AnimationPlayer
var arms: AnimationPlayer
var geoms: Array[GeometryInstance3D] = []
var holders := {}         ## name -> Node3D in a hand or on the back
var worn := {}
var current := ""
var arms_until := 0.0
var idle_clip := "idle"
var walk_clip := "walk"
var run_clip := "run"
var lean := Vector2.ZERO  ## forward and side lean of the whole body, radians
var raise := 0.0          ## the right arm held up (the umbrella)
var skip := 1             ## pose only every so many ticks
var _wait := 0
var _owed := 0.0
var _flash := 0.0
var _twins_open := false


var tint := Color.WHITE  ## over the painting; the dark robes need more than 1


static func make(what: String, height := 1.5, colour := Color.WHITE) -> Rig:
	var r := Rig.new()
	r.kind = what
	r.tall = height
	r.tint = colour
	r._build()
	return r


static func _prepare(what: String, scene_path := "") -> Dictionary:
	if _kinds.has(what):
		return _kinds[what]
	var k := {"scene": load(scene_path if scene_path != "" else P % what)}
	var from: Node = k.scene.instantiate()
	var lib := AnimationLibrary.new()
	var player: AnimationPlayer = from.find_children("*", "AnimationPlayer", true, false)[0]
	for id in player.get_animation_list():
		lib.add_animation(String(id).get_file(), player.get_animation(id))
	if KINDS.has(what) and KINDS[what].has("moves"):
		var more: AnimationLibrary = load("res://chars/%s_moves.res" % what)
		for id in more.get_animation_list():
			if lib.has_animation(id):
				lib.remove_animation(id)
			lib.add_animation(id, more.get_animation(id))
	var up := AnimationLibrary.new()
	for id in lib.get_animation_list():
		var a := lib.get_animation(id)
		_in_place(a)
		var loops := false
		for l: String in LOOPS:
			loops = loops or String(id).contains(l)
		a.loop_mode = Animation.LOOP_LINEAR if loops and not String(id).contains("rush") else Animation.LOOP_NONE
		if what == "hero":
			var half: Animation = a.duplicate(true)
			for t in range(half.get_track_count() - 1, -1, -1):
				var bone := String(half.track_get_path(t)).get_slice(":", 1)
				for l: String in LEGS:
					if bone.ends_with(l):
						half.remove_track(t)
						break
			up.add_animation(id, half)
	k["lib"] = lib
	k["up"] = up
	from.free()
	_kinds[what] = k
	return k


static func _in_place(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with(":Hips") or a.track_get_key_count(t) == 0:
			continue
		var v0: Vector3 = a.track_get_key_value(t, 0)
		for i in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, i)
			a.track_set_key_value(t, i, Vector3(v0.x, v.y, v0.z))


## A long, bounding stride out of a short one: the legs swing wider about their middle, the hips lift more.
static func _stride(a: Animation, wide: float, lift: float) -> Animation:
	var out: Animation = a.duplicate(true)
	for t in out.get_track_count():
		var path := String(out.track_get_path(t))
		var c := out.track_get_key_count(t)
		if c < 2:
			continue
		if out.track_get_type(t) == Animation.TYPE_ROTATION_3D and (path.ends_with("UpLeg") or path.ends_with("Leg")):
			var q0: Quaternion = out.track_get_key_value(t, 0)
			var sum := Vector4()
			for i in c:
				var q: Quaternion = out.track_get_key_value(t, i)
				if q.dot(q0) < 0.0:
					q = -q
				sum += Vector4(q.x, q.y, q.z, q.w)
			sum = sum.normalized()
			var mid := Quaternion(sum.x, sum.y, sum.z, sum.w)
			var by := wide if path.ends_with("UpLeg") else lerpf(1.0, wide, 0.45)
			for i in c:
				var d: Quaternion = (mid.inverse() * (out.track_get_key_value(t, i) as Quaternion)).normalized()
				if d.w < 0.0:
					d = -d
				var ang := d.get_angle()
				if ang > 0.001:
					out.track_set_key_value(t, i, (mid * Quaternion(d.get_axis().normalized(), ang * by)).normalized())
		elif out.track_get_type(t) == Animation.TYPE_POSITION_3D and path.ends_with(":Hips"):
			var mean := 0.0
			for i in c:
				mean += (out.track_get_key_value(t, i) as Vector3).y / c
			for i in c:
				var v: Vector3 = out.track_get_key_value(t, i)
				v.y = mean + (v.y - mean) * lift
				out.track_set_key_value(t, i, v)
	return out


func _build() -> void:
	var fresh := not _kinds.has(kind)
	var k := _prepare(kind)
	if fresh and kind == "hero":
		for id: String in ["twin_run", "knight_run", "run"]:
			k.lib.add_animation(id + "_sprint", _stride(k.lib.get_animation(id), 1.55, 2.4))
	model = k.scene.instantiate()
	add_child(model)
	model.rotation.y = PI
	var about: Dictionary = KINDS.get(kind, {"h": 1.2})
	model.scale = Vector3.ONE * tall / about.h
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for p: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		legs = p
	for id in legs.get_animation_library_list():
		legs.remove_animation_library(id)
	legs.add_animation_library("", k.lib)
	legs.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if kind == "hero":
		arms = AnimationPlayer.new()
		legs.get_parent().add_child(arms)
		arms.root_node = legs.root_node
		arms.add_animation_library("", k.up)
		arms.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	idle_clip = about.get("idle", "idle_calm" if kind == "hero" else "idle")
	walk_clip = about.get("walk_clip", "walk")
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).ends_with("_far"):
			mi.visible = false
			continue
		if body == null:
			body = mi
		_coat(mi, mi == body)
	if about.has("curl"):
		_close_hands(k, about.curl)
	play(idle_clip, 1.0, 0.0)
	legs.advance(randf() * 2.0)


## The one material of a mesh: painted light, an ink line, a shadow on the ground.
func _coat(mi: MeshInstance3D, own := false, shine := 0.0, shadow := true) -> ShaderMaterial:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	var src := mi.get_active_material(0)
	var t: Texture2D = src.albedo_texture if src is BaseMaterial3D else null
	var col: Color = src.albedo_color if src is BaseMaterial3D else Color.WHITE
	if own or kind != "hero":
		col = Color(col.r * tint.r, col.g * tint.g, col.b * tint.b)
	var m := _material(t, col, shine, own, shadow)
	if own:
		mat = m
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, m)
	geoms.append(mi)
	return m


func _material(t: Texture2D, col: Color, shine: float, own: bool, shadow: bool) -> ShaderMaterial:
	var key := [t, col, shine, shadow]
	if not own and _mats.has(key):
		return _mats[key]
	if _line == null:
		_line = ShaderMaterial.new()
		_line.shader = load("res://shaders/line.gdshader")
		_shadow = ShaderMaterial.new()
		_shadow.shader = load("res://shaders/shadow.gdshader")
		_shadow.render_priority = -5
		if G.world:
			_shadow.set_shader_parameter("height", G.world.height_tex)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/actor.gdshader")
	m.set_shader_parameter("albedo", t)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("marked", 1.0 if own and kind == "hero" else 0.0)
	var ink := _line
	if shadow:
		ink = _line.duplicate()
		ink.next_pass = _shadow
	m.next_pass = ink
	if not own:
		_mats[key] = m
	return m


# ---------------------------------------------------------------- hands, weapons, clothes
## The open hands closed round a grip (and into fists), once, in the mesh itself.
func _close_hands(k: Dictionary, curl: Dictionary) -> void:
	if not k.has("grip"):
		var src := body.mesh as ArrayMesh
		var u := 1.0 / maxf((model.global_basis.inverse() * skel.global_basis).get_scale().x if is_inside_tree() else (skel.transform.basis.get_scale().x * (skel.get_parent() as Node3D).transform.basis.get_scale().x), 0.000001)
		for shape: String in ["grip", "fist"]:
			var out := ArrayMesh.new()
			for s in src.get_surface_count():
				var arr := src.surface_get_arrays(s)
				for hand: String in curl:
					_curl(arr, hand, curl[hand], u, curl[hand][2 if shape == "grip" else 3])
				arr[Mesh.ARRAY_TANGENT] = null
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			k[shape] = out
	body.mesh = k.fist
	for s in body.mesh.get_surface_count():
		body.set_surface_override_material(s, mat)


func _curl(arr: Array, hand: String, cfg: Array, u: float, r_m: float) -> void:
	var skin := body.skin
	var bone := skel.find_bone(hand)
	var bi := -1
	for b in skin.get_bind_count():
		var bn := skin.get_bind_name(b)
		if (bn != &"" and String(bn) == hand) or (bn == &"" and skin.get_bind_bone(b) == bone):
			bi = b
	if bi < 0:
		return
	var bp := skin.get_bind_pose(bi)
	var back := bp.affine_inverse()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)
	var knuckle: float = cfg[0] * u
	var side: float = cfg[1]
	var depth := 0.019 * u
	var hw := PackedFloat32Array()
	hw.resize(verts.size())
	var plate := 0.0
	var nf := 0
	for v in verts.size():
		var w := 0.0
		for i in per:
			if bones[v * per + i] == bi:
				w += weights[v * per + i]
		hw[v] = w
		if w >= 0.9:
			var pv := bp * verts[v]
			if pv.y > knuckle:
				plate += pv.x
				nf += 1
	plate = plate / nf if nf > 0 else 0.0
	var r := r_m * u
	var cx := plate + side * r
	for v in verts.size():
		var w := hw[v]
		if w < 0.5:
			continue
		var p := bp * verts[v]
		var nb := (bp.basis * normals[v]).normalized()
		var h := (p.x - plate) * -side
		var q := p
		var nq := nb
		if p.y > knuckle and h > -depth:
			var ang := (p.y - knuckle) / r
			q = Vector3(cx - side * (r + h) * cos(ang), knuckle + (r + h) * sin(ang), p.z)
			nq = Basis(Vector3(0, 0, 1), -ang * side) * nb
		var d := Vector2(q.x - cx, q.y - knuckle)
		if d.length() < r * 0.9 and d.length() > 0.0001:
			var to := d.normalized() * r * 0.9
			q = Vector3(cx + to.x, knuckle + to.y, q.z)
		var f := clampf((w - 0.5) * 4.0, 0.0, 1.0)
		verts[v] = verts[v].lerp(back * q, f)
		normals[v] = normals[v].slerp((back.basis * nq).normalized(), f).normalized()
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals


func grip(closed: bool) -> void:
	var k: Dictionary = _kinds[kind]
	if k.has("grip") and body.mesh != k["grip" if closed else "fist"]:
		body.mesh = k["grip" if closed else "fist"]


## Puts a prop on a bone. Offsets in metres of the figure as made, turns in degrees.
func hold(id: String, path: String, bone: String, at: Vector3, turn: Vector3, size: float, shine := 0.5) -> Node3D:
	drop(id)
	if path == "":
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var node := Node3D.new()
	att.add_child(node)
	var inv := 1.0 / _bone_scale()
	node.position = at * inv
	node.rotation_degrees = turn
	node.scale = Vector3.ONE * size * inv
	var prop: Node3D = load(path).instantiate()
	node.add_child(prop)
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		_coat(mi, false, shine)
	holders[id] = att
	return node


func drop(id: String) -> void:
	if holders.has(id):
		for mi in holders[id].find_children("*", "MeshInstance3D", true, false):
			geoms.erase(mi)
		holders[id].queue_free()
		holders.erase(id)


func _bone_scale() -> float:
	var s := skel.transform.basis.get_scale().x
	var up := skel.get_parent() as Node3D
	while up != null and up != model:
		s *= up.transform.basis.get_scale().x
		up = up.get_parent() as Node3D
	return maxf(s, 0.000001)


func show_prop(id: String, on: bool) -> void:
	if holders.has(id):
		holders[id].visible = on


## head, chest, gloves: names in gear/. armor, boots: names in gear/paint/.
func wear(what: Dictionary) -> void:
	if kind != "hero":
		return
	for part: String in ["paint_a", "paint_b"]:
		var id: String = what.get(part, "")
		mat.set_shader_parameter(part, load("res://gear/paint/%s.png" % id) if id != "" else null)
	for part: String in ["head", "chest", "gloves"]:
		var id: String = what.get(part, "")
		if worn.has(part):
			if worn[part].get_meta("id") == id:
				continue
			geoms.erase(worn[part])
			worn[part].queue_free()
			worn.erase(part)
		if id == "":
			continue
		var made := _piece(id, "Head" if part == "head" else "")
		var mi := MeshInstance3D.new()
		mi.mesh = made[0]
		mi.skin = body.skin
		mi.transform = body.transform
		mi.set_meta("id", id)
		body.get_parent().add_child(mi)
		mi.skeleton = mi.get_path_to(skel)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_surface_override_material(0, _material(made[1], Color.WHITE, 0.25, false, false))
		geoms.append(mi)
		worn[part] = mi


func _piece(id: String, bone: String) -> Array:
	if _pieces.has(id):
		return _pieces[id]
	var from: Node = load("res://gear/%s.glb" % id).instantiate()
	var made := from.find_child(id, true, false) as MeshInstance3D
	if made == null:
		made = from.find_children("*", "MeshInstance3D", true, false)[0]
	var t := (made.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
	var a := made.mesh.surface_get_arrays(0)
	if a[Mesh.ARRAY_BONES] == null:
		var bi := 0
		for b in body.skin.get_bind_count():
			var bn := body.skin.get_bind_name(b)
			if String(bn) == bone or (bn == &"" and body.skin.get_bind_bone(b) == skel.find_bone(bone)):
				bi = b
		var c: int = a[Mesh.ARRAY_VERTEX].size()
		var one := PackedInt32Array()
		var full := PackedFloat32Array()
		one.resize(c * 4)
		full.resize(c * 4)
		for i in c:
			one[i * 4] = bi
			full[i * 4] = 1.0
		a[Mesh.ARRAY_BONES] = one
		a[Mesh.ARRAY_WEIGHTS] = full
	a[Mesh.ARRAY_COLOR] = null
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	from.free()
	_pieces[id] = [m, t]
	return _pieces[id]


# ---------------------------------------------------------------- moving
func has(clip: String) -> bool:
	return legs.has_animation(clip)


func length(clip: String) -> float:
	return legs.get_animation(clip).length if legs.has_animation(clip) else 0.5


func play(clip: String, speed := 1.0, blend := 0.12, from := -1.0) -> void:
	if not legs.has_animation(clip):
		return
	current = clip
	if from >= 0.0:
		legs.stop(true)
	legs.play(clip, blend, speed)
	if from >= 0.0:
		legs.seek(from, false)


## A clip on the upper body only, over whatever the legs do.
func play_arms(clip: String, speed := 1.0, from := 0.0, lasts := -1.0) -> void:
	if arms == null:
		play(clip, speed, 0.08, from)
		return
	arms.stop(true)
	arms.play(clip, 0.0, speed)
	arms.seek(from, false)
	arms_until = lasts if lasts > 0.0 else (length(clip) - from) / speed


func stop_arms() -> void:
	arms_until = 0.0
	if arms:
		arms.stop(true)


## Standing, walking or running at so many m/s.
func loco(speed: float, blend := 0.16) -> void:
	var about: Dictionary = KINDS.get(kind, {})
	var s := tall / float(about.get("h", 1.2))
	if speed < 0.3:
		if current != idle_clip:
			play(idle_clip, 1.0, blend)
		return
	var walk: float = float(about.get("walk", 0.6)) * s
	var run: float = float(about.get("run", 1.9)) * s
	if speed < walk * 2.2 and legs.has_animation(walk_clip):
		var by := clampf(speed / walk, 0.6, 1.9)
		if current != walk_clip:
			play(walk_clip, by, blend)
		legs.speed_scale = 1.0
		legs.play(walk_clip, blend, by)
		return
	var clip := run_clip
	if speed > run * 3.0 and legs.has_animation(run_clip + "_sprint"):
		clip = run_clip + "_sprint"
	var by := clampf(speed / run, 0.7, 2.1)
	if clip.ends_with("_sprint"):
		by = clampf(speed / (run * 2.7), 1.0, 2.0)
	if current != clip:
		current = clip
	legs.play(clip, blend, by)


func tick(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		every("flash", _flash)
	_owed += delta
	_wait += 1
	if _wait < skip:
		return
	_wait = 0
	legs.advance(_owed)
	if arms_until > 0.0:
		arms_until -= _owed
		arms.advance(_owed)
		if arms_until <= 0.0:
			arms.stop(true)
	if raise > 0.01:
		_raise_arm()
	_owed = 0.0
	model.rotation = Vector3(-lean.x, PI, lean.y)


func _raise_arm() -> void:
	for step: Array in [["RightArm", "RightForeArm", Vector3(-0.25, 1.0, 0.18)], ["RightForeArm", "RightHand", Vector3(0.12, 1.0, 0.10)]]:
		var b := skel.find_bone(step[0])
		var tip := skel.find_bone(step[1])
		var g := skel.get_bone_global_pose(b)
		var now := (skel.get_bone_global_pose(tip).origin - g.origin).normalized()
		var want: Vector3 = (skel.global_basis.inverse() * (global_basis * (step[2] as Vector3))).normalized()
		var turn := Quaternion(now, now.slerp(want, raise).normalized())
		var up := skel.get_bone_parent(b)
		var pg := skel.get_bone_global_pose(up).basis.orthonormalized()
		skel.set_bone_pose_rotation(b, (pg.inverse() * Basis(turn) * g.basis.orthonormalized()).get_rotation_quaternion())


func at(bone: String) -> Vector3:
	var b := skel.find_bone(bone)
	return skel.global_transform * skel.get_bone_global_pose(b).origin if b >= 0 else global_position + Vector3(0, tall * 0.6, 0)


# ---------------------------------------------------------------- looks
func every(param: String, v: Variant) -> void:
	for g in geoms:
		g.set_instance_shader_parameter(param, v)


func flash(v := 1.0) -> void:
	_flash = v
	every("flash", v)


func glow(c: Color, v: float) -> void:
	every("glow", Color(c, v))
