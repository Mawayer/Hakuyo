extends RefCounted
## Unified Hero Armor, Boots, Cosmetic & Rarity Leaf Swap Helper (Pack 40a + 40b).
## One instance per hero, bound once after CharacterVisual finishes _apply_toon() and _curl_hands().
## Supports T1 Driftwood (40a), T2 Cedar (40b), Boss 1 Rare Armor (Sea-Gate Bulwark / Tidewalker Haori),
## Castaway cosmetic override, and Hakuyo Rarity Leaf Effects (D152).

const CASTAWAY := &"castaway"
const RARITY_SHADER_PATH := "res://kit/rarity_leaves.gdshader"

const LAYER_PATHS := {
	&"guardian": {
		&"armor": {
			&"t1": "res://kit/t1/guardian_armor.png",
			&"t2": "res://kit/t2_guardian_armor.png",
			&"rare": "res://kit/rare_guardian_armor.png",
		},
		&"boots": {
			&"t1": "res://kit/t1/guardian_boots.png",
			&"t2": "res://kit/t2_guardian_boots.png",
		},
	},
	&"duelist": {
		&"armor": {
			&"t1": "res://kit/t1/duelist_armor.png",
			&"t2": "res://kit/t2_duelist_armor.png",
			&"rare": "res://kit/rare_duelist_armor.png",
		},
		&"boots": {
			&"t1": "res://kit/t1/duelist_boots.png",
			&"t2": "res://kit/t2_duelist_boots.png",
		},
	},
}

## Rigid Layer-B shoulder attachments per (class, armor_tier).
## Each entry: [side_name ("Left"|"Right"), sign_x (+1|-1), prop_glb_path]
const PAD_PATHS := {
	&"guardian": {
		&"t1": [
			["Left", 1.0, "res://assets/props/guard_pad_l/guard_pad_l.glb"],
			["Right", -1.0, "res://assets/props/guard_pad_r/guard_pad_r.glb"],
		],
		&"t2": [
			["Left", 1.0, "res://assets/props/t2_guard_pad_l/t2_guard_pad_l.glb"],
			["Right", -1.0, "res://assets/props/t2_guard_pad_r/t2_guard_pad_r.glb"],
		],
		&"rare": [
			["Left", 1.0, "res://assets/props/rare_guard_pad_l/rare_guard_pad_l.glb"],
			["Right", -1.0, "res://assets/props/rare_guard_pad_r/rare_guard_pad_r.glb"],
		],
	},
	&"duelist": {
		&"t1": [],
		&"t2": [
			["Left", 1.0, "res://assets/props/t2_duelist_pad_l/t2_duelist_pad_l.glb"],
		],
		&"rare": [
			["Left", 1.0, "res://assets/props/rare_duelist_pad_l/rare_duelist_pad_l.glb"],
		],
	},
}

## Item ID aliases so callers can pass either tier shorthand (&"t2", &"rare") or canon item IDs.
const ARMOR_ALIASES := {
	&"": &"", &"none": &"",
	&"t1": &"t1", &"driftwood": &"t1", &"driftwood_guard": &"t1", &"driftwood_skirmisher": &"t1",
	&"t2": &"t2", &"cedar": &"t2", &"cedar_bastion": &"t2", &"cedar_gale": &"t2",
	&"rare": &"rare", &"sea_gate_bulwark": &"rare", &"tidewalker_haori": &"rare",
}
const BOOTS_ALIASES := {
	&"": &"", &"none": &"",
	&"t1": &"t1", &"driftwood": &"t1", &"driftwood_greaves": &"t1", &"driftwood_wraps": &"t1",
	&"t2": &"t2", &"cedar": &"t2", &"cedar_greaves": &"t2", &"cedar_shin_wraps": &"t2",
}

## Hakuyo Rarity Leaf Effect Presets (D152).
## Amber is the active Bell Warden Rare Armor tier; all five presets share one 1-draw MultiMesh shader.
const RARITY_PRESETS := {
	&"blank":   {"count": 0, "outer": Color(0.95, 0.95, 0.95, 1.0), "vein": Color(1.00, 1.00, 1.00, 1.0), "speed": 0.25, "scale": 0.85, "opacity": 0.00, "h_span": 0.65},
	&"verdant": {"count": 3, "outer": Color(0.36, 0.79, 0.46, 1.0), "vein": Color(0.87, 0.99, 0.91, 1.0), "speed": 0.26, "scale": 0.88, "opacity": 0.64, "h_span": 0.68},
	&"amber":   {"count": 6, "outer": Color(0.94, 0.60, 0.24, 1.0), "vein": Color(1.00, 0.95, 0.78, 1.0), "speed": 0.34, "scale": 1.08, "opacity": 0.90, "h_span": 0.76},
	&"crimson": {"count": 7, "outer": Color(0.88, 0.27, 0.32, 1.0), "vein": Color(1.00, 0.82, 0.84, 1.0), "speed": 0.38, "scale": 1.12, "opacity": 0.90, "h_span": 0.80},
	&"gilded":  {"count": 8, "outer": Color(0.96, 0.78, 0.29, 1.0), "vein": Color(1.00, 0.99, 0.88, 1.0), "speed": 0.40, "scale": 1.16, "opacity": 0.94, "h_span": 0.84},
}

var wardrobe: Array[StringName] = [CASTAWAY]
var outfit: StringName = &""
var style: StringName = &"guardian"
var armor_tier: StringName = &""
var boots_tier: StringName = &""
var rarity: StringName = &"blank"
var rarity_leaves_under_cosmetic := false

var _vis: Variant
var _body: MeshInstance3D
var _sk: Skeleton3D
var _mat: ShaderMaterial
var _base: Texture2D
var _composite: ImageTexture
var _pads: Array = []
var _pad_key := ""
var _tex_key := ""
var _tex_cache: Dictionary = {}
var _scene_cache: Dictionary = {}
var _leaf_node: MultiMeshInstance3D
var _leaf_mat: ShaderMaterial
var _leaf_mesh: ArrayMesh


func bind(visual: Node) -> void:
	_vis = visual
	_sk = _vis.skeleton
	_body = _vis._hand_meshes[0][0]
	_mat = _body.get_surface_override_material(0)
	_base = _mat.get_shader_parameter("albedo_texture")
	assert(_base.get_size() == Vector2(1024, 1024))
	assert(_sk.get_bone_count() == 24)
	_ensure_leaf_node()


## Backwards-compatible with 40a (bools map to T1 Driftwood) and extended for T1 / T2 / Rare + Rarity.
func set_gear(which: StringName, armor_spec: Variant, boots_spec: Variant, rarity_spec: StringName = &"") -> void:
	assert(which in LAYER_PATHS)
	style = which
	armor_tier = _norm_armor(armor_spec)
	boots_tier = _norm_boots(boots_spec)
	if rarity_spec != &"":
		assert(rarity_spec in RARITY_PRESETS)
		rarity = rarity_spec
	else:
		rarity = &"amber" if armor_tier == &"rare" else &"blank"
	_refresh()


func set_rarity(rarity_spec: StringName) -> void:
	assert(rarity_spec in RARITY_PRESETS)
	rarity = rarity_spec
	_refresh_leaves()


func set_leaf_time_override(t: float) -> void:
	if _leaf_mat:
		_leaf_mat.set_shader_parameter("time_override", t)


func equip_castaway() -> void:
	if not wardrobe.has(CASTAWAY):
		return
	wardrobe.erase(CASTAWAY)
	outfit = CASTAWAY
	_refresh()


func unequip_outfit() -> void:
	if outfit == &"":
		return
	wardrobe.append(outfit)
	outfit = &""
	_refresh()


## Syncs hero OTS screen_door / death dissolve / flash / quickening to mounted pads and rarity leaves.
func sync_fx_state() -> void:
	if _body == null:
		return
	for pad in _pads:
		var mi: MeshInstance3D = pad[2]
		for p in [&"flash", &"screen_door", &"dissolve", &"quickening_glow"]:
			var val: Variant = _body.get_instance_shader_parameter(p)
			if val != null:
				mi.set_instance_shader_parameter(p, val)
	if _leaf_mat:
		var sd_v: Variant = _body.get_instance_shader_parameter(&"screen_door")
		var dis_v: Variant = _body.get_instance_shader_parameter(&"dissolve")
		var sd := float(sd_v) if sd_v != null else 0.0
		var dis := float(dis_v) if dis_v != null else 0.0
		_leaf_mat.set_shader_parameter("fade_mask", clampf(1.0 - maxf(sd * 1.4, dis * 1.6), 0.0, 1.0))


func _norm_armor(spec: Variant) -> StringName:
	if typeof(spec) == TYPE_BOOL:
		return &"t1" if spec else &""
	var sn := StringName(str(spec))
	assert(sn in ARMOR_ALIASES, "Unknown armor spec: " + str(spec))
	return ARMOR_ALIASES[sn]


func _norm_boots(spec: Variant) -> StringName:
	if typeof(spec) == TYPE_BOOL:
		return &"t1" if spec else &""
	var sn := StringName(str(spec))
	assert(sn in BOOTS_ALIASES, "Unknown boots spec: " + str(spec))
	return BOOTS_ALIASES[sn]


func _load_layer_image(path: String) -> Image:
	if not _tex_cache.has(path):
		var tex := load(path) as Texture2D
		assert(tex != null, "Missing armor layer texture: " + path)
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		_tex_cache[path] = img
	return _tex_cache[path]


func _load_pad_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		var ps := load(path) as PackedScene
		assert(ps != null, "Missing armor pad GLB: " + path)
		_scene_cache[path] = ps
	return _scene_cache[path]


func _refresh() -> void:
	var bare := outfit == CASTAWAY or (armor_tier == &"" and boots_tier == &"")
	var tkey := "base" if bare else "%s-%s-%s" % [style, armor_tier, boots_tier]
	if tkey != _tex_key:
		_tex_key = tkey
		if bare:
			_mat.set_shader_parameter("albedo_texture", _base)
		else:
			var img := _base.get_image()
			if img.is_compressed():
				img.decompress()
			img.clear_mipmaps()
			img.convert(Image.FORMAT_RGBA8)
			if armor_tier != &"":
				var a_path: String = LAYER_PATHS[style][&"armor"][armor_tier]
				var a_img := _load_layer_image(a_path)
				img.blend_rect(a_img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
			if boots_tier != &"":
				var b_path: String = LAYER_PATHS[style][&"boots"][boots_tier]
				var b_img := _load_layer_image(b_path)
				img.blend_rect(b_img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
			img.generate_mipmaps()
			if _composite == null:
				_composite = ImageTexture.create_from_image(img)
			else:
				_composite.update(img)
			_mat.set_shader_parameter("albedo_texture", _composite)

	var desired_pad_key := "" if (outfit == CASTAWAY or armor_tier == &"") else "%s-%s" % [style, armor_tier]
	if desired_pad_key != _pad_key:
		_unmount()
		_pad_key = desired_pad_key
		if desired_pad_key != "":
			var specs: Array = PAD_PATHS[style].get(armor_tier, [])
			if not specs.is_empty():
				for row in specs:
					_mount(row[0], row[1], _load_pad_scene(row[2]))
				if not _sk.skeleton_updated.is_connected(_fit):
					_sk.skeleton_updated.connect(_fit)
				_fit()
	_refresh_leaves()
	sync_fx_state()


func _mount(side: String, sign_x: float, scene: PackedScene) -> void:
	var bone_name := side + "Shoulder"
	var anchor := BoneAttachment3D.new()
	anchor.name = "ArmorPad_" + side
	_sk.add_child(anchor)
	anchor.bone_name = bone_name
	var part: Node3D = scene.instantiate()
	anchor.add_child(part)
	_vis._apply_toon(anchor)
	var mi: MeshInstance3D = part.find_children("*", "MeshInstance3D", true, false)[0]
	for p in [&"flash", &"screen_door", &"dissolve", &"quickening_glow"]:
		var val: Variant = _body.get_instance_shader_parameter(p)
		if val != null:
			mi.set_instance_shader_parameter(p, val)
	var bi := _sk.find_bone(bone_name)
	var bind := _sk.get_bone_global_rest(bi).affine_inverse()
	for i in _body.skin.get_bind_count():
		if _body.skin.get_bind_name(i) == bone_name:
			bind = _body.skin.get_bind_pose(i)
			break
	var bind_inv := bind.affine_inverse()
	var upper := _sk.find_bone(side + "Arm")
	var origin_y := (bind_inv * (_sk.get_bone_global_rest(bi).affine_inverse() * _sk.get_bone_global_rest(upper).origin)).y
	_pads.append([anchor, part, mi, bi, _sk.find_bone(side + "ForeArm"), bind, sign_x, origin_y, bind_inv])


func _fit() -> void:
	# Clavicle-mounted elbow-hinged pauldron fit (matches 40a envelope, precomputed bind_inv).
	for pad in _pads:
		var bind: Transform3D = pad[5]
		var side: float = pad[6]
		var bind_inv: Transform3D = pad[8]
		var elbow := bind_inv * (_sk.get_bone_global_pose(pad[3]).affine_inverse() * _sk.get_bone_global_pose(pad[4]).origin)
		var dy: float = elbow.y - pad[7]
		var reach := clampf((dy + 0.075) / 0.09, 0.0, 1.0)
		var high := clampf((dy - 0.010) / 0.08, 0.0, 1.0)
		var lift := Basis(Vector3.BACK, side * reach * 0.48)
		var roll := Basis(Vector3.RIGHT, -0.30 * reach - high * 1.08)
		var hinge := Vector3.UP * 0.034
		var offset := Vector3(0.144 * side, 0.677, 0.008) + roll * (hinge - lift * hinge)
		pad[1].transform = bind * Transform3D(roll * lift, offset)


func _unmount() -> void:
	if _sk != null and _sk.skeleton_updated.is_connected(_fit):
		_sk.skeleton_updated.disconnect(_fit)
	for pad in _pads:
		_vis._geoms.erase(pad[2])
		pad[0].hide()
		pad[0].queue_free()
	_pads.clear()
	_pad_key = ""


func _ensure_leaf_node() -> void:
	if _leaf_node != null:
		return
	_leaf_mesh = _build_leaf_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _leaf_mesh
	mm.instance_count = 8
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-0.7, 0.0, -0.7), Vector3(1.4, 1.4, 1.4))
	for i in 8:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	_leaf_mat = ShaderMaterial.new()
	_leaf_mat.shader = load(RARITY_SHADER_PATH)
	_leaf_mat.render_priority = 5
	_leaf_node = MultiMeshInstance3D.new()
	_leaf_node.name = "RarityLeaves"
	_leaf_node.multimesh = mm
	_leaf_node.material_override = _leaf_mat
	_leaf_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaf_node.visible = false
	_vis.add_child(_leaf_node)


func _refresh_leaves() -> void:
	if _leaf_node == null:
		return
	var show_leaves := (outfit != CASTAWAY or rarity_leaves_under_cosmetic) and armor_tier != &""
	var cfg: Dictionary = RARITY_PRESETS.get(rarity, RARITY_PRESETS[&"blank"])
	var cnt: int = cfg.count if show_leaves else 0
	_leaf_node.multimesh.visible_instance_count = cnt
	_leaf_node.visible = cnt > 0
	if cnt > 0:
		_leaf_mat.set_shader_parameter("color_outer", cfg.outer)
		_leaf_mat.set_shader_parameter("color_vein", cfg.vein)
		_leaf_mat.set_shader_parameter("speed", cfg.speed)
		_leaf_mat.set_shader_parameter("leaf_scale", cfg.scale)
		_leaf_mat.set_shader_parameter("opacity", cfg.opacity)
		_leaf_mat.set_shader_parameter("height_span", cfg.h_span)


## Builds a 10-triangle curved Hakuyo willow-camellia leaf (0.056 m x 0.118 m) with UV.x = vein ridge.
func _build_leaf_mesh() -> ArrayMesh:
	var verts := PackedVector3Array([
		Vector3(0.000, -0.058, 0.0),     # 0 stem base
		Vector3(0.002, -0.022, 0.0),     # 1 lower midrib
		Vector3(0.004,  0.018, 0.0),     # 2 upper midrib
		Vector3(-0.006, 0.060, 0.0),     # 3 curved leaf apex
		Vector3(-0.020, -0.032, 0.0),    # 4 lower-left curve
		Vector3(-0.028,  0.004, 0.0),    # 5 mid-left belly
		Vector3(-0.020,  0.036, 0.0),    # 6 upper-left taper
		Vector3( 0.022, -0.028, 0.0),    # 7 lower-right curve
		Vector3( 0.030,  0.008, 0.0),    # 8 mid-right belly
		Vector3( 0.018,  0.038, 0.0),    # 9 upper-right taper
	])
	var uvs := PackedVector2Array([
		Vector2(0.85, 0.00),
		Vector2(1.00, 0.34),
		Vector2(1.00, 0.68),
		Vector2(0.95, 1.00),
		Vector2(0.04, 0.22),
		Vector2(0.02, 0.52),
		Vector2(0.05, 0.80),
		Vector2(0.04, 0.26),
		Vector2(0.02, 0.56),
		Vector2(0.05, 0.82),
	])
	var tris := PackedInt32Array([
		0, 4, 1,  1, 4, 5,  1, 5, 2,  2, 5, 6,  2, 6, 3,
		0, 1, 7,  1, 8, 7,  1, 2, 8,  2, 9, 8,  2, 3, 9,
	])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = tris
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func clear() -> void:
	_unmount()
	if _leaf_node != null:
		_leaf_node.hide()
		_leaf_node.queue_free()
		_leaf_node = null
	_leaf_mat = null
	_leaf_mesh = null
	if _mat != null and _base != null:
		_mat.set_shader_parameter("albedo_texture", _base)
	_composite = null
	_tex_cache.clear()
	_scene_cache.clear()
	_tex_key = ""
	_pad_key = ""
