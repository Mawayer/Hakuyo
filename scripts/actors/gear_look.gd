class_name GearLook
extends RefCounted
## Dresses one CharacterVisual in what is worn. Cloth is painted over the body's own texture (patches in
## assets/gear), hats, helmets, capes and shoulder pads are rigid pieces hung on a bone, a weapon skin is
## another texture for the weapon, and a rare armor lets a few leaves drift (D152).
## Looks only: stats are Game.gear_totals(). An outfit covers armor, gloves and boots; a hat covers the helmet.
## The armor pieces and the shoulder fit are packs 40a and 40b (Deliverables/astra, Deliverables/neon).

const LEAF_SHADER := preload("res://shaders/rarity_leaves.gdshader")
const FX: Array[StringName] = [&"flash", &"screen_door", &"dissolve", &"quickening_glow"]
const LEAVES := {
	"verdant": {"count": 3, "outer": Color(0.36, 0.79, 0.46), "vein": Color(0.87, 0.99, 0.91), "speed": 0.26, "scale": 0.88, "opacity": 0.64, "h_span": 0.68},
	"amber": {"count": 6, "outer": Color(0.94, 0.60, 0.24), "vein": Color(1.00, 0.95, 0.78), "speed": 0.34, "scale": 1.08, "opacity": 0.90, "h_span": 0.76},
	"crimson": {"count": 7, "outer": Color(0.88, 0.27, 0.32), "vein": Color(1.00, 0.82, 0.84), "speed": 0.38, "scale": 1.12, "opacity": 0.90, "h_span": 0.80},
	"gilded": {"count": 8, "outer": Color(0.96, 0.78, 0.29), "vein": Color(1.00, 0.99, 0.88), "speed": 0.40, "scale": 1.16, "opacity": 0.94, "h_span": 0.84},
}

const PAINTED_MOST := 6
static var _painted := {}  ## patch names -> the body wearing them: the hero and the window's share it
static var _waiting := {}  ## patch names -> the looks that asked for them while they are being painted
static var _tasks := {}

var pieces := {}  ## what hangs on him now, for the tests: key ("head", "cape", a pad's name) -> prop name
var patches: Array[String] = []  ## and what is painted on
var skin := {}  ## weapon section -> texture name

var _vis: CharacterVisual
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _base: Texture2D
var _anchors := {}  # key -> BoneAttachment3D
var _pads := []  # [part, shoulder bone, elbow bone, bind pose, side, rest height, inverse bind]
var _leaves: MultiMeshInstance3D

static var _images := {}


func _init(visual: CharacterVisual) -> void:
	_vis = visual
	if visual._hand_meshes.is_empty():
		return  # a placeholder body: nothing to dress
	_body = visual._hand_meshes[0][0]
	_mat = _body.get_surface_override_material(0)
	_base = _mat.get_shader_parameter("albedo_texture")
	_image(_base)  # read back now, while the game loads


## gear and looks: slot -> item id. Only what changed is rebuilt.
func dress(gear: Dictionary, looks: Dictionary, show_helmet := true) -> void:
	if _body == null:
		return
	var outfit: StringName = looks.get(&"outfit", &"")
	var armor: StringName = gear.get(&"armor", &"") if outfit == &"" else &""
	var paint: Array[String] = []
	for id: StringName in ([outfit] if outfit != &"" else [armor, gear.get(&"boots", &"")]):
		var patch: String = ItemDB.look(id).get("patch", "")
		if patch != "":
			paint.append(patch)
	_paint(paint)

	var want := {}
	var head: StringName = looks.get(&"hat", &"")
	if head == &"" and show_helmet:
		head = gear.get(&"helmet", &"")
	want["head"] = ItemDB.look(head).get("prop", "")
	want["cape"] = ItemDB.look(looks.get(&"cape", &"")).get("prop", "")
	# a cape lies over the shoulders, so the pads go: never more than three pieces at once (D150)
	for pad: String in ItemDB.look(armor).get("pads", []) if want["cape"] == "" else []:
		want["pad_l" if pad.ends_with("_l") else "pad_r"] = pad
	for key: String in ["head", "cape", "pad_l", "pad_r"]:
		_hang(key, want.get(key, ""))

	skin = ItemDB.look(looks.get(&"weapon_skin", &"")).get("skin", {})
	apply_skin()
	_drift(ItemDB.rarity(armor) if armor != &"" else "blank")


# ---------------------------------------------------------------- cloth
func _paint(names: Array[String]) -> void:
	if names == patches:
		return
	patches = names
	if names.is_empty():
		_mat.set_shader_parameter("albedo_texture", _base)
		return
	var key := "|".join(names)
	if _painted.has(key):
		_mat.set_shader_parameter("albedo_texture", _painted[key])
		return
	var bare := _image(_base)
	if bare == null:
		return  # headless: textures have no pixels to read
	if _waiting.has(key):
		_waiting[key].append(self)
		return
	_waiting[key] = [self]
	_tasks[key] = WorkerThreadPool.add_task(_mix.bind(bare, names.duplicate(), key))


## On a worker thread: blending two megapixel pictures in a frame would stop a fight. He keeps his old
## clothes for the few frames it takes.
static func _mix(bare: Image, names: Array[String], key: String) -> void:
	var img: Image = bare.duplicate()
	for n in names:
		var layer: Image = load("res://assets/gear/%s.png" % n)
		if layer:
			if layer.get_format() != Image.FORMAT_RGBA8:
				layer = layer.duplicate()
				layer.convert(Image.FORMAT_RGBA8)
			img.blend_rect(layer, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	img.generate_mipmaps()
	_mixed.call_deferred(img, key)


static func _mixed(img: Image, key: String) -> void:
	WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.erase(key)
	if _painted.size() >= PAINTED_MOST:
		_painted.erase(_painted.keys()[0])
	_painted[key] = ImageTexture.create_from_image(img)
	for look: GearLook in _waiting[key]:
		if "|".join(look.patches) == key:  # he may have changed again meanwhile
			look._mat.set_shader_parameter("albedo_texture", _painted[key])
	_waiting.erase(key)


static func _image(tex: Texture2D) -> Image:
	if not _images.has(tex):
		var img := tex.get_image()
		if img == null or img.is_empty():
			return null
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		_images[tex] = img
	return _images[tex]


# ---------------------------------------------------------------- rigid pieces
func _hang(key: String, prop: String) -> void:
	if pieces.get(key, "") == prop:
		return
	if _anchors.has(key):
		var old: BoneAttachment3D = _anchors[key]
		for g in old.find_children("*", "GeometryInstance3D", true, false):
			_vis._geoms.erase(g)
		_pads = _pads.filter(func(p: Array) -> bool: return not old.is_ancestor_of(p[0]))
		old.hide()
		old.queue_free()
		_anchors.erase(key)
	pieces.erase(key)
	if prop != "":
		pieces[key] = prop
		_mount(key, load("res://assets/props/%s/%s.glb" % [prop, prop]))
	var fits := _vis.skeleton.skeleton_updated.is_connected(_fit)
	if _pads.is_empty() == fits:
		if fits:
			_vis.skeleton.skeleton_updated.disconnect(_fit)
		else:
			_vis.skeleton.skeleton_updated.connect(_fit)
	_fit()


## Every piece is modelled in the body mesh's own space, so its bone's bind pose puts it in place.
func _mount(key: String, scene: PackedScene) -> void:
	var sk := _vis.skeleton
	var side := {"pad_l": "Left", "pad_r": "Right"}.get(key, "") as String
	var bone_name: String = {"head": "Head", "cape": "Spine"}.get(key, side + "Shoulder")
	var anchor := BoneAttachment3D.new()
	anchor.name = "Gear_" + key
	sk.add_child(anchor)
	anchor.bone_name = bone_name
	_anchors[key] = anchor
	var part := scene.instantiate() as Node3D
	anchor.add_child(part)
	_vis._apply_toon(anchor)
	for g: GeometryInstance3D in anchor.find_children("*", "GeometryInstance3D", true, false):
		for p in FX:
			var now: Variant = _body.get_instance_shader_parameter(p)
			if now != null:
				g.set_instance_shader_parameter(p, now)
	var bone := sk.find_bone(bone_name)
	var bind := sk.get_bone_global_rest(bone).affine_inverse()
	for i in _body.skin.get_bind_count():
		if _body.skin.get_bind_name(i) == bone_name:
			bind = _body.skin.get_bind_pose(i)
	part.transform = bind
	if side != "":
		var back := bind.affine_inverse()
		var arm := sk.get_bone_global_rest(bone).affine_inverse() * sk.get_bone_global_rest(sk.find_bone(side + "Arm")).origin
		_pads.append([part, bone, sk.find_bone(side + "ForeArm"), bind, 1.0 if side == "Left" else -1.0, (back * arm).y, back])


## The shoulder pads lift and roll with the elbow, so a raised arm never cuts through one.
func _fit() -> void:
	var sk := _vis.skeleton
	for pad: Array in _pads:
		var side: float = pad[4]
		var elbow: Vector3 = pad[6] * (sk.get_bone_global_pose(pad[1]).affine_inverse() * sk.get_bone_global_pose(pad[2]).origin)
		var dy: float = elbow.y - pad[5]
		var reach := clampf((dy + 0.075) / 0.09, 0.0, 1.0)
		var high := clampf((dy - 0.010) / 0.08, 0.0, 1.0)
		var lift := Basis(Vector3.BACK, side * reach * 0.48)
		var roll := Basis(Vector3.RIGHT, -0.30 * reach - high * 1.08)
		var hinge := Vector3.UP * 0.034
		pad[0].transform = pad[3] * Transform3D(roll * lift, Vector3(0.144 * side, 0.677, 0.008) + roll * (hinge - lift * hinge))


# ---------------------------------------------------------------- weapon skin
## Also called when the Duelist's drawn pair is first built, which happens later than dressing.
func apply_skin() -> void:
	for section: StringName in _vis._weapons:
		var props: Array[Node3D] = [_vis._weapons[section][1]]
		if section == &"prop_sword" and _vis.twin_prop:
			props.append(_vis.twin_prop)
		var tex: Texture2D = load("res://assets/gear/%s.png" % skin[String(section)]) if skin.has(String(section)) else null
		for prop in props:
			for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
				for s in mi.get_surface_override_material_count():
					var mat := mi.get_surface_override_material(s) as ShaderMaterial
					if mat == null:
						continue
					if not mat.has_meta(&"own_texture"):
						mat.set_meta(&"own_texture", mat.get_shader_parameter("albedo_texture"))
					mat.set_shader_parameter("albedo_texture", tex if tex else mat.get_meta(&"own_texture"))


# ---------------------------------------------------------------- leaves
func _drift(rarity: String) -> void:
	if not LEAVES.has(rarity):
		if _leaves:
			_leaves.visible = false
		return
	if _leaves == null:
		_leaves = _build_leaves()
		_vis.add_child(_leaves)
	var cfg: Dictionary = LEAVES[rarity]
	var mat := _leaves.material_override as ShaderMaterial
	_leaves.multimesh.visible_instance_count = cfg.count
	_leaves.visible = true
	mat.set_shader_parameter("color_outer", cfg.outer)
	mat.set_shader_parameter("color_vein", cfg.vein)
	mat.set_shader_parameter("speed", cfg.speed)
	mat.set_shader_parameter("leaf_scale", cfg.scale)
	mat.set_shader_parameter("opacity", cfg.opacity)
	mat.set_shader_parameter("height_span", cfg.h_span)
	fade_leaves()


## The leaves go with him when the camera or death fades him out.
func fade_leaves() -> void:
	if _leaves == null or not _leaves.visible:
		return
	var door: Variant = _body.get_instance_shader_parameter(&"screen_door")
	var gone: Variant = _body.get_instance_shader_parameter(&"dissolve")
	var out := maxf(float(door) * 1.4 if door != null else 0.0, float(gone) * 1.6 if gone != null else 0.0)
	(_leaves.material_override as ShaderMaterial).set_shader_parameter("fade_mask", clampf(1.0 - out, 0.0, 1.0))


static func _build_leaves() -> MultiMeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, -0.058, 0), Vector3(0.002, -0.022, 0), Vector3(0.004, 0.018, 0), Vector3(-0.006, 0.060, 0),
			Vector3(-0.020, -0.032, 0), Vector3(-0.028, 0.004, 0), Vector3(-0.020, 0.036, 0), Vector3(0.022, -0.028, 0), Vector3(0.030, 0.008, 0), Vector3(0.018, 0.038, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.85, 0), Vector2(1, 0.34), Vector2(1, 0.68), Vector2(0.95, 1), Vector2(0.04, 0.22),
			Vector2(0.02, 0.52), Vector2(0.05, 0.80), Vector2(0.04, 0.26), Vector2(0.02, 0.56), Vector2(0.05, 0.82)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 4, 1, 1, 4, 5, 1, 5, 2, 2, 5, 6, 2, 6, 3, 0, 1, 7, 1, 8, 7, 1, 2, 8, 2, 9, 8, 2, 3, 9])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ArrayMesh.new()
	(mm.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mm.instance_count = 8
	mm.custom_aabb = AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 1.4, 1.4))
	for i in 8:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.name = "RarityLeaves"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = LEAF_SHADER
	mat.render_priority = 5
	node.material_override = mat
	return node
