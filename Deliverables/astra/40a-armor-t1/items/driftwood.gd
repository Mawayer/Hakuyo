extends RefCounted
## One instance per hero, bound once after CharacterVisual loads the rig.
## Copy items/ to res://kit/ and the two pads to their prop directories (NOTES.md).
const CASTAWAY := &"castaway"
const L := preload("res://assets/props/guard_pad_l/guard_pad_l.glb")
const R := preload("res://assets/props/guard_pad_r/guard_pad_r.glb")
const LAYERS := {
	&"guardian": [preload("res://kit/guardian_armor.png"),preload("res://kit/guardian_boots.png")],
	&"duelist": [preload("res://kit/duelist_armor.png"),preload("res://kit/duelist_boots.png")]
}
var wardrobe: Array[StringName] = [CASTAWAY]
var outfit: StringName = &""
var style: StringName = &"guardian"
var armor := false
var boots := false
var _vis: Variant
var _body: MeshInstance3D
var _sk: Skeleton3D
var _mat: ShaderMaterial
var _base: Texture2D
var _composite: ImageTexture
var _pads := []
var _key := ""

func bind(visual: Node) -> void:
	_vis = visual
	_sk = _vis.skeleton
	_body = _vis._hand_meshes[0][0]
	_mat = _body.get_surface_override_material(0)
	_base = _mat.get_shader_parameter("albedo_texture")
	assert(_base.get_size() == Vector2(1024,1024))
	assert(_sk.get_bone_count() == 24)

func set_gear(which: StringName, has_armor: bool, has_boots: bool) -> void:
	assert(which in LAYERS)
	style = which
	armor = has_armor
	boots = has_boots
	_refresh()

func equip_castaway() -> void:
	if not wardrobe.has(CASTAWAY): return
	wardrobe.erase(CASTAWAY)
	outfit = CASTAWAY
	_refresh()

func unequip_outfit() -> void:
	if outfit == &"": return
	wardrobe.append(outfit)
	outfit = &""
	_refresh()

func _refresh() -> void:
	var bare := outfit == CASTAWAY or not (armor or boots)
	var key := "base" if bare else "%s-%s-%s" % [style,armor,boots]
	if key == _key: return
	_key = key
	if bare:
		_mat.set_shader_parameter("albedo_texture",_base)
	else:
		var img := _base.get_image()
		if img.is_compressed(): img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		for i in 2:
			if not [armor,boots][i]: continue
			var layer: Image = LAYERS[style][i].get_image()
			if layer.is_compressed(): layer.decompress()
			layer.clear_mipmaps()
			layer.convert(Image.FORMAT_RGBA8)
			img.blend_rect(layer,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i.ZERO)
		img.generate_mipmaps()
		if _composite == null:
			_composite = ImageTexture.create_from_image(img)
		else:
			_composite.update(img)
		_mat.set_shader_parameter("albedo_texture",_composite)
	if not bare and style == &"guardian" and armor:
		if _pads.is_empty():
			_mount("Left",1.0,L)
			_mount("Right",-1.0,R)
			_sk.skeleton_updated.connect(_fit)
			_fit()
	else:
		_unmount()

func _mount(side: String, sign_x: float, scene: PackedScene) -> void:
	var name := side+"Shoulder"
	var anchor := BoneAttachment3D.new()
	anchor.name = "Driftwood"+side
	_sk.add_child(anchor)
	anchor.bone_name = name
	var part: Node3D = scene.instantiate()
	anchor.add_child(part)
	_vis._apply_toon(anchor)
	var mi: MeshInstance3D = part.find_children("*","MeshInstance3D",true,false)[0]
	for p in [&"flash",&"screen_door",&"dissolve",&"quickening_glow"]:
		mi.set_instance_shader_parameter(p,_body.get_instance_shader_parameter(p))
	var bi := _sk.find_bone(name)
	var bind := _sk.get_bone_global_rest(bi).affine_inverse()
	for i in _body.skin.get_bind_count():
		if _body.skin.get_bind_name(i) == name:
			bind = _body.skin.get_bind_pose(i)
			break
	var upper := _sk.find_bone(side+"Arm")
	var origin_y := (bind.affine_inverse() * (_sk.get_bone_global_rest(bi).affine_inverse() * _sk.get_bone_global_rest(upper).origin)).y
	_pads.append([anchor,part,mi,bi,_sk.find_bone(side+"ForeArm"),bind,sign_x,origin_y])

func _fit() -> void:
	# A hinged leather saddle. Follow the clavicle and lift only as the elbow rises.
	for pad in _pads:
		var bind: Transform3D = pad[5]
		var side: float = pad[6]
		var elbow := bind.affine_inverse() * (_sk.get_bone_global_pose(pad[3]).affine_inverse() * _sk.get_bone_global_pose(pad[4]).origin)
		var dy: float = elbow.y - pad[7]
		var reach := clampf((dy + 0.075)/0.09,0,1)
		var high := clampf((dy - 0.010)/0.08,0,1)
		var lift := Basis(Vector3.BACK,side*reach*0.48)
		var roll := Basis(Vector3.RIGHT,-0.30*reach-high*1.08)
		var hinge := Vector3.UP*0.034
		var offset := Vector3(0.144*side,0.677,0.008)+roll*(hinge-lift*hinge)
		pad[1].transform = bind * Transform3D(roll*lift,offset)

func _unmount() -> void:
	if _sk.skeleton_updated.is_connected(_fit):
		_sk.skeleton_updated.disconnect(_fit)
	for pad in _pads:
		_vis._geoms.erase(pad[2])
		pad[0].hide()
		pad[0].queue_free()
	_pads.clear()

func clear() -> void:
	_unmount()
	_mat.set_shader_parameter("albedo_texture",_base)
	_composite = null
	_key = ""

