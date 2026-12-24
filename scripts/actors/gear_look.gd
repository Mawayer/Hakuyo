class_name GearLook
extends RefCounted
## Dresses one CharacterVisual in what is worn. Cloth is painted over the body's own texture (patches in
## assets/gear), hats, helmets, capes and shoulder pads are rigid pieces hung on a bone, a fitted chest bends
## with his own bones (D195, tools/gear_art/fitted.py), the weapon and the
## shield wear their item's own model (or the weapon skin's), and gear above Blank lets leaves drift (D152).
## Looks only: stats are Game.gear_totals(). An outfit covers armor, gloves and boots; a hat covers the helmet.
## The armor pieces and the shoulder fit are packs 40a and 40b, the weapons pack 39 (Deliverables/astra,
## Deliverables/neon). A look never moves a hit: blades are measured once, from the model in assets.cfg.

const FX: Array[StringName] = [&"flash", &"screen_door", &"dissolve"]
const PAINTED_MOST := 6
const UNDER_CAPE := "_under_cape"  ## a fitted chest's second mesh, without its shoulder plates
static var _painted := {}  ## patch names -> the body wearing them: the hero and the window's share it
static var _waiting := {}  ## patch names -> the looks that asked for them while they are being painted
static var _tasks := {}

var pieces := {}  ## what hangs on him now, for the tests: key ("head", "cape", "chest", a pad's name) -> prop name
var patches: Array[String] = []  ## and what is painted on
var skin := {}  ## weapon section -> texture name
var arms := {}  ## prop section -> the model shown, "" for the one in assets.cfg

var _vis: CharacterVisual
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _base: Texture2D
var _anchors := {}  # key -> BoneAttachment3D, or a fitted piece's holder
var _pads := []  # [part, shoulder bone, elbow bone, bind pose, side, rest height, inverse bind]
var _leaves: RarityLeaves
var _held := {}  # slot -> the item whose model shows: &"weapon", &"shield"

static var _images := {}
static var _scenes := {}  ## prop -> its scene, or null while a thread still reads it from the disk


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
	# a cape lies over the shoulders, so the pads go: never more than four pieces at once (D195)
	for pad: String in ItemDB.look(armor).get("pads", []) if want["cape"] == "" else []:
		want["pad_l" if pad.ends_with("_l") else "pad_r"] = pad
	var fit: String = ItemDB.look(armor).get("fit", "")
	if fit != "":  # its shoulder plates go under a cape too
		want["chest"] = fit + (UNDER_CAPE if want["cape"] != "" else "")
	for key: String in ["head", "cape", "chest", "pad_l", "pad_r"]:
		_hang(key, want.get(key, ""))
	_vis.carry_over_cape(want["cape"] != "")

	skin = ItemDB.look(looks.get(&"weapon_skin", &"")).get("skin", {})
	_held = {&"weapon": gear.get(&"weapon", &""), &"shield": gear.get(&"shield", &"")}
	arm()

	var clothes: Array[StringName] = [armor]
	if outfit == &"":
		clothes.append(gear.get(&"boots", &""))
	if head != &"" and ItemDB.type(head) == "gear":
		clothes.append(head)
	var best := 0
	for id in clothes:
		best = maxi(best, ItemDB.RARITIES.find(ItemDB.rarity(id)))
	_drift(ItemDB.RARITIES[best])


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
## Reads the pieces of these items ahead of time, on a thread: one from the disk takes about 10 ms, and a set
## put on in a fight would drop frames. Pieces nobody carries any more are let go.
static func fetch(ids: Array) -> void:
	var need := {}
	for id: StringName in ids:
		var look := ItemDB.look(id)
		for prop: String in [look.get("prop", ""), look.get("fit", "")] + look.get("pads", []):
			if prop != "":
				need[prop] = true
	for prop: String in _scenes.keys():
		if not need.has(prop) and (_scenes[prop] != null or ResourceLoader.load_threaded_get_status(_file(prop)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			_scene(prop)  # a finished request is only let go once it is collected
			_scenes.erase(prop)
	for prop: String in need:
		if not _scenes.has(prop) and ResourceLoader.load_threaded_request(_file(prop)) == OK:
			_scenes[prop] = null


static func _scene(prop: String) -> PackedScene:
	if not _scenes.has(prop):
		return load(_file(prop))
	if _scenes[prop] == null:
		_scenes[prop] = ResourceLoader.load_threaded_get(_file(prop))
	return _scenes[prop]


static func _file(prop: String) -> String:
	return "res://assets/props/%s/%s.glb" % [prop, prop]


func _hang(key: String, prop: String) -> void:
	if pieces.get(key, "") == prop:
		return
	if _anchors.has(key):
		var old: Node3D = _anchors[key]
		for g in old.find_children("*", "GeometryInstance3D", true, false):
			_vis._geoms.erase(g)
			if g is MeshInstance3D:
				g.mesh = null  # see set_prop_model
		_pads = _pads.filter(func(p: Array) -> bool: return not old.is_ancestor_of(p[0]))
		old.hide()
		old.queue_free()
		_anchors.erase(key)
	pieces.erase(key)
	if prop != "":
		pieces[key] = prop
		var scene := _scene(prop.trim_suffix(UNDER_CAPE))
		if key == "chest":
			_wear(key, prop, scene)
		else:
			_mount(key, scene)
	var fits := _vis.skeleton.skeleton_updated.is_connected(_fit)
	if _pads.is_empty() == fits:
		if fits:
			_vis.skeleton.skeleton_updated.disconnect(_fit)
		else:
			_vis.skeleton.skeleton_updated.connect(_fit)
	_fit()


## A fitted piece is a mesh on his own skeleton: it brings the same bones in the same order.
func _wear(key: String, prop: String, scene: PackedScene) -> void:
	var from := scene.instantiate()
	var made := from.find_child(prop, true, false) as MeshInstance3D
	var part := MeshInstance3D.new()
	part.mesh = made.mesh
	part.skin = made.skin
	from.free()
	var holder := Node3D.new()
	holder.name = "Gear_" + key
	_body.get_parent().add_child(holder)
	holder.transform = _body.transform
	holder.add_child(part)
	part.skeleton = part.get_path_to(_vis.skeleton)
	part.custom_aabb = _body.custom_aabb
	_anchors[key] = holder
	_vis._apply_toon(holder)
	match_fx(holder)


## Every rigid piece is modelled in the body mesh's own space, so its bone's bind pose puts it in place.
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
	match_fx(anchor)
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


## A piece put on in the middle of a flash or a fade joins in.
func match_fx(root: Node) -> void:
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		for p in FX:
			var now: Variant = _body.get_instance_shader_parameter(p)
			if now != null:
				g.set_instance_shader_parameter(p, now)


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


# ---------------------------------------------------------------- weapon and shield
## Puts the held items' models in place. Also called when the Duelist's second blade is first built, which
## happens later than dressing.
func arm() -> void:
	for slot: StringName in _held:
		var look := ItemDB.look(_held[slot])
		var section := section_of(_held[slot])
		if section == &"":
			continue
		var model: String = "" if skin.has(String(section)) else look.get("model", "")
		arms[section] = model
		if section == &"prop_buckler":
			_vis.set_prop_model(_vis.shield_prop, model)
		else:
			_vis.set_prop_model(_vis._weapons[section][1], model)
			if section == &"prop_sword" and _vis.twin_prop:
				_vis.set_prop_model(_vis.twin_prop, look.get("left", model) if model != "" else "")
	apply_skin()


## The prop in assets.cfg an item stands for, or &"" for one that is not held (a charm).
static func section_of(id: StringName) -> StringName:
	if ItemDB.slot(id) == &"weapon":
		return &"prop_pike" if ItemDB.role_of(id) == &"guardian" else &"prop_sword"
	return &"prop_buckler" if ItemDB.slot(id) == &"shield" and ItemDB.role_of(id) == &"guardian" else &""


## The colour of the blade's ribbon: the weapon's own, or the class's when it has none.
func trail(otherwise: Color, left := false) -> Color:
	var look := ItemDB.look(_held.get(&"weapon", &""))
	if not look.has("trail") or skin.has(String(section_of(_held[&"weapon"]))):
		return otherwise
	return Color(String(look.trail_left if left and look.has("trail_left") else look.trail))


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
## body: the best rarity of the clothes. The weapon's own leaves come off the blade, the shield's off its face.
func _drift(body: String) -> void:
	var held := []
	for slot: StringName in _held:
		var section := section_of(_held[slot])
		var kind := ItemDB.rarity(_held[slot])
		if section == &"" or not RarityLeaves.KINDS.has(kind) or skin.has(String(section)):
			continue
		var points := []
		if section == &"prop_buckler":
			if _vis.shield_shown:
				points = [[_vis.shield_prop, Vector3(0, 0.12, 0.12)]]
		elif section == _vis.weapon_section and _vis.weapon_shown:
			var prop: Node3D = _vis._weapons[section][1]
			points = [[prop, Vector3(0, 0.62, 0)]]
			if kind != "verdant":  # a second one off the other blade, or lower on the pike
				points.append([_vis.twin_prop if _vis.twins and _vis.twin_prop else prop, Vector3(0, 0.45, 0)])
		held.append([kind, points])
	if _leaves == null:
		if not RarityLeaves.KINDS.has(body) and held.is_empty():
			return
		_leaves = RarityLeaves.new()
		_vis.add_child(_leaves)
	_leaves.show_for(body, held)
	fade_leaves()


## The weapon in use, or whether it shows, has changed: its leaves come and go with it.
func held_changed() -> void:
	if not _held.is_empty():
		_drift(_leaves.body if _leaves else "blank")


## The leaves go with him when the camera or death fades him out.
func fade_leaves() -> void:
	if _leaves == null or not _leaves.visible:
		return
	var door: Variant = _body.get_instance_shader_parameter(&"screen_door")
	var gone: Variant = _body.get_instance_shader_parameter(&"dissolve")
	_leaves.fade(1.0 - maxf(float(door) * 1.4 if door != null else 0.0, float(gone) * 1.6 if gone != null else 0.0))
