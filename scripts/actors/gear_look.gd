class_name GearLook
extends RefCounted
## Dresses one CharacterVisual in what is worn. Cloth is painted over the body's own texture (patches in
## assets/gear), hats, helmets and capes are rigid pieces hung on a bone, chests and gloves bend with his own
## bones (D195, D214, tools/gear_art/fitted.py), the weapon and the shield wear their item's own model (or the
## weapon skin's), and gear above Blank lets leaves drift (D152).
## Looks only: stats are Game.gear_totals(). An outfit covers armor, gloves and boots; a hat covers the helmet.
## The armor's paint is packs 40a and 40b, the weapons pack 39 (Deliverables/astra, Deliverables/neon). A look never moves a hit: blades are measured once, from the model in assets.cfg.

const FX: Array[StringName] = [&"flash", &"screen_door", &"dissolve"]
const PAINTED_MOST := 6
const UNDER_CAPE := "_under_cape"  ## a fitted chest's second mesh, without its shoulder plates
const BONE := {"head": "Head", "cape": "Spine"}  ## the rigid pieces' bones
const SPOT := {"head": Vector2(0, 0), "chest": Vector2(0.5, 0), "gloves": Vector2(0, 0.5), "cape": Vector2(0.5, 0.5)}  ## each one's quarter of the picture
const BEHIND_HAIR := {"hlm_driftwood_cap": 0.07, "hlm_cedar_kabuto": 0.07, "hlm_shrine_kabuto": 0.07,
	"cos_ferry_hat": 0.06, "cos_woven_rain_kasa": 0.03}  ## metres more than his hair, for the pike on his back (D221)
const SHEET := 1024
const SEWN_MOST := 6
static var _painted := {}  ## patch names -> the body wearing them: the hero and the window's share it
static var _waiting := {}  ## patch names -> the looks that asked for them while they are being painted
static var _sewn := {}  ## pieces worn together -> [their mesh, its picture]: the hero and the window's share it
static var _sewing := {}  ## the same -> the looks that asked for them while they are being sewn
static var _tasks := {}

var pieces := {}  ## what he wears now: "head", "cape", "chest", "gloves" -> prop name
var patches: Array[String] = []  ## and what is painted on
var skin := {}  ## weapon section -> texture name
var arms := {}  ## prop section -> the model shown, "" for the one in assets.cfg

var _vis: CharacterVisual
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _base: Texture2D
var _worn: MeshInstance3D  # all of it, on his own skeleton
var _cloth: ShaderMaterial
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
	want["chest"] = ItemDB.look(armor).get("fit", "")
	if want["chest"] != "" and want["cape"] != "":  # a cape lies over the shoulders, so the plates go
		want["chest"] += UNDER_CAPE
	want["gloves"] = ItemDB.look(gear.get(&"gloves", &"")).get("fit", "") if outfit == &"" else ""
	for part: String in want.keys():
		if want[part] == "":
			want.erase(part)
	_wear(want)  # never more than four pieces at once (D195)
	_vis.carry_over_cape(want.has("cape"))
	_vis.stand_off(BEHIND_HAIR.get(want.get("head", ""), 0.0))

	skin = ItemDB.look(looks.get(&"weapon_skin", &"")).get("skin", {})
	_held = {&"weapon": gear.get(&"weapon", &""), &"shield": gear.get(&"shield", &"")}
	arm()

	var clothes: Array[StringName] = [armor]
	if outfit == &"":
		clothes.append_array([gear.get(&"boots", &""), gear.get(&"gloves", &"")])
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


# ---------------------------------------------------------------- pieces with a shape
## Reads the pieces of these items ahead of time, on a thread: one from the disk takes about 10 ms, and a set
## put on in a fight would drop frames. Pieces nobody carries any more are let go.
static func fetch(ids: Array) -> void:
	var need := {}
	for id: StringName in ids:
		var look := ItemDB.look(id)
		for prop: String in [look.get("prop", ""), look.get("fit", "")]:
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


## Everything worn is sewn into one mesh with one picture, so a full set costs one draw and not one for each piece
## (D215). It happens on a thread: he keeps his old gear for the few frames it takes, as with the cloth.
func _wear(want: Dictionary) -> void:
	if want == pieces:
		return
	pieces = want
	var key := _key()
	if want.is_empty():
		_show([null, null])
	elif _sewn.has(key):
		_show(_sewn[key])
	elif _sewing.has(key):
		_sewing[key].append(self)
	else:
		_sewing[key] = [self]
		var bones := {}
		for part: String in BONE:
			bones[part] = _bind_index(BONE[part])
		var scenes := {}
		for part: String in want:
			scenes[part] = _scene(want[part].trim_suffix(UNDER_CAPE))
		_tasks[key] = WorkerThreadPool.add_task(_sew.bind(want.duplicate(), scenes, bones, key))


func _key() -> String:
	return "|".join(pieces.keys().map(func(part: String) -> String: return part + ":" + pieces[part]))


## The mesh and its picture go on together.
func _show(made: Array) -> void:
	if _worn == null:
		if made[0] == null:
			return
		_worn = MeshInstance3D.new()
		_worn.name = "Gear"
		_body.get_parent().add_child(_worn)
		_worn.transform = _body.transform
		_worn.skin = _body.skin
		_worn.skeleton = _worn.get_path_to(_vis.skeleton)
		_worn.custom_aabb = _body.custom_aabb
		_worn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vis._geoms.append(_worn)
		_cloth = Game.make_toon_material(made[1], Color.WHITE, true)
		match_fx(_worn)
	_worn.visible = made[0] != null
	_worn.mesh = made[0]
	if made[0]:
		_cloth.set_shader_parameter("albedo_texture", made[1])
		_worn.set_surface_override_material(0, _cloth)


static func _sew(want: Dictionary, scenes: Dictionary, bones: Dictionary, key: String) -> void:
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	all[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	all[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	all[Mesh.ARRAY_COLOR] = PackedColorArray()
	all[Mesh.ARRAY_BONES] = PackedInt32Array()
	all[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
	all[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var sheet: Image = null
	for part: String in want:
		var from: Node = scenes[part].instantiate()
		var made := from.find_child(want[part], true, false) as MeshInstance3D
		if made == null:  # a rigid piece may be the scene's only mesh, under another name
			made = from.find_children("*", "MeshInstance3D", true, false)[0]
		var a := made.mesh.surface_get_arrays(0)
		var tex := (made.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		var count: int = a[Mesh.ARRAY_VERTEX].size()
		var first: int = all[Mesh.ARRAY_VERTEX].size()
		all[Mesh.ARRAY_VERTEX].append_array(a[Mesh.ARRAY_VERTEX])
		all[Mesh.ARRAY_NORMAL].append_array(a[Mesh.ARRAY_NORMAL])
		var spot: Vector2 = SPOT[part]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in count:
			uv[i] = uv[i] * 0.5 + spot
		all[Mesh.ARRAY_TEX_UV].append_array(uv)
		if a[Mesh.ARRAY_COLOR] == null:  # no outline of its own: along the normals
			var white := PackedColorArray()
			white.resize(count)
			white.fill(Color.WHITE)
			a[Mesh.ARRAY_COLOR] = white
		all[Mesh.ARRAY_COLOR].append_array(a[Mesh.ARRAY_COLOR])
		if a[Mesh.ARRAY_BONES] == null:  # a rigid piece hangs on one bone
			var one := PackedInt32Array()
			var full := PackedFloat32Array()
			one.resize(count * 4)
			full.resize(count * 4)
			for i in count:
				one[i * 4] = bones[part]
				full[i * 4] = 1.0
			a[Mesh.ARRAY_BONES] = one
			a[Mesh.ARRAY_WEIGHTS] = full
		all[Mesh.ARRAY_BONES].append_array(a[Mesh.ARRAY_BONES])
		all[Mesh.ARRAY_WEIGHTS].append_array(a[Mesh.ARRAY_WEIGHTS])
		var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in tris.size():
			tris[i] += first
		all[Mesh.ARRAY_INDEX].append_array(tris)
		from.free()
		var img := tex.get_image()
		if img == null or img.is_empty():
			continue  # headless: textures have no pixels to read
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() != SHEET / 2:
			img.resize(SHEET / 2, SHEET / 2)
		if sheet == null:
			sheet = Image.create_empty(SHEET, SHEET, false, Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(spot * SHEET))
	if sheet:
		sheet.generate_mipmaps()
	_sewed.call_deferred(all, sheet, key)


static func _sewed(all: Array, sheet: Image, key: String) -> void:
	WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.erase(key)
	if _sewn.size() >= SEWN_MOST:
		_sewn.erase(_sewn.keys()[0])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	_sewn[key] = [mesh, ImageTexture.create_from_image(sheet) if sheet else null]
	for look: GearLook in _sewing[key]:
		if look._key() == key and is_instance_valid(look._body):  # he may have changed again meanwhile
			look._show(_sewn[key])
	_sewing.erase(key)


## Every piece is modelled in the body mesh's own space, so a rigid one needs only its bone's place in his skin.
func _bind_index(bone: String) -> int:
	for i in _body.skin.get_bind_count():
		if _body.skin.get_bind_name(i) == bone or (_body.skin.get_bind_name(i) == &"" and _body.skin.get_bind_bone(i) == _vis.skeleton.find_bone(bone)):
			return i
	return 0


## A piece put on in the middle of a flash or a fade joins in.
func match_fx(root: Node) -> void:
	var parts := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		parts.append(root)
	for g: GeometryInstance3D in parts:
		for p in FX:
			var now: Variant = _body.get_instance_shader_parameter(p)
			if now != null:
				g.set_instance_shader_parameter(p, now)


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
