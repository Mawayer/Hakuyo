class_name CharacterVisual
extends Node3D
## "Visual" pivot of an actor. Loads the model listed in config/assets.cfg
## (section = config_section) or builds a primitive chibi placeholder.
## Applies the toon material and exposes flash / dissolve per instance (props included).
##
## Real models: auto-fitted to `height` metres with the feet on the floor,
## facing turned by facing_offset_deg, root motion removed from every clip
## (the game moves the actor, clips play in place), loop modes set from the
## `<section>_clips` table, props attached to hand bones.

@export var config_section := "hero"
@export_enum("hero", "monster") var placeholder_kind := "hero"
## Height of the pivot (placeholder leans and rolls happen around mid-body).
@export var pivot_height := 0.45

var model_root: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var is_placeholder := true
var _geoms: Array[GeometryInstance3D] = []
var _clips := {}  # logical name -> {clip, loop, start, end, impact, ...}
var _current := &""


func _ready() -> void:
	var scene := AssetConfig.load_resource(config_section, "model") as PackedScene
	if scene:
		model_root = scene.instantiate() as Node3D
		if model_root:
			is_placeholder = false
			add_child(model_root)
			_setup_model()
	if model_root == null:
		model_root = _build_placeholder()
		add_child(model_root)
		position.y = pivot_height
		model_root.position.y = -pivot_height


# ================================================================ public API
func set_flash(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("flash", v)


func set_dissolve(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("dissolve", v)


func has_anims() -> bool:
	return anim_player != null and not _clips.is_empty()


func has_clip(logical: StringName) -> bool:
	return _clips.has(logical) and anim_player.has_animation(_clips[logical].clip)


func clip(logical: StringName) -> Dictionary:
	return _clips.get(logical, {})


## Plays a logical clip (see [<section>_clips] in assets.cfg).
## from < 0 = the clip's configured start. Re-playing the current looping clip only updates speed.
func play(logical: StringName, speed := 1.0, from := -1.0, blend := 0.08, restart := true) -> void:
	if not has_anims() or not has_clip(logical):
		return
	var c: Dictionary = _clips[logical]
	if logical == _current and not restart:
		anim_player.speed_scale = speed
		return
	_current = logical
	anim_player.speed_scale = speed
	anim_player.play(c.clip, blend)
	var t: float = c.get("start", 0.0) if from < 0.0 else from
	if t > 0.0:
		anim_player.seek(t, true)


func set_speed(speed: float) -> void:
	if anim_player:
		anim_player.speed_scale = speed


func current_time() -> float:
	return anim_player.current_animation_position if anim_player and anim_player.is_playing() else 0.0


func current_clip() -> StringName:
	return _current


## Speed that makes the clip go from its start to its impact frame in `seconds`.
func speed_to_impact(logical: StringName, seconds: float) -> float:
	var c := clip(logical)
	if c.is_empty():
		return 1.0
	var span: float = c.get("impact", 0.3) - c.get("start", 0.0)
	return clampf(span / maxf(seconds, 0.01), 0.25, 6.0)


## Speed that plays the clip's [start, end] span in `seconds`.
func speed_to_fit(logical: StringName, seconds: float) -> float:
	var c := clip(logical)
	if c.is_empty() or not has_clip(logical):
		return 1.0
	var e: float = c.get("end", anim_player.get_animation(c.clip).length)
	return clampf((e - c.get("start", 0.0)) / maxf(seconds, 0.01), 0.25, 6.0)


# ================================================================ model setup
func _setup_model() -> void:
	skeleton = _find(model_root, "Skeleton3D") as Skeleton3D
	anim_player = _find(model_root, "AnimationPlayer") as AnimationPlayer
	_apply_toon(model_root)
	var extra := float(AssetConfig.get_value(config_section, "scale", 1.0))
	if skeleton:
		# Rigged models come at real size (Meshy rig height); skinned vertices ignore
		# their node transform, so only the root is scaled and the feet stay at the origin.
		model_root.scale *= extra
		print("[Visual] %s: rigged model, height %.2f m (from bones)" % [config_section, _skeleton_height() * extra])
	else:
		# static model: fit to `height`, feet on the floor
		var target_h := float(AssetConfig.get_value(config_section, "height", 1.2))
		var aabb := _model_aabb()
		var s := target_h / aabb.size.y if aabb.size.y > 0.001 else 1.0
		model_root.scale *= s * extra
		model_root.position = Vector3(0, -aabb.position.y * model_root.scale.y, 0)
	model_root.rotation_degrees.y = float(AssetConfig.get_value(config_section, "facing_offset_deg", 180.0))
	_load_clips()
	_attach_props()


## Rest-pose height from the highest and lowest bone (world metres).
func _skeleton_height() -> float:
	var lo := INF
	var hi := -INF
	for b in skeleton.get_bone_count():
		var y := (skeleton.global_transform * skeleton.get_bone_global_rest(b)).origin.y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo


func _model_aabb() -> AABB:
	var out := AABB()
	var first := true
	var inv := model_root.global_transform.affine_inverse()
	for n in _all_children(model_root):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var box: AABB = (inv * mi.global_transform) * mi.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


func _load_clips() -> void:
	if anim_player == null:
		return
	var table: Variant = AssetConfig.get_value(config_section, "clips", {})
	if typeof(table) != TYPE_DICTIONARY:
		return
	_clips = table
	for logical in _clips:
		var c: Dictionary = _clips[logical]
		if not anim_player.has_animation(c.clip):
			push_warning("[Visual] %s: clip '%s' not in model (logical '%s')" % [config_section, c.clip, logical])
			continue
		var a := anim_player.get_animation(c.clip)
		a.loop_mode = Animation.LOOP_LINEAR if c.get("loop", false) else Animation.LOOP_NONE
		_strip_root_motion(a)
	anim_player.playback_default_blend_time = 0.08
	if has_clip(&"idle"):
		play(&"idle")


## Clips play in place: the root bone keeps its height motion but not its ground travel.
func _strip_root_motion(a: Animation) -> void:
	if a.has_meta(&"in_place"):
		return
	a.set_meta(&"in_place", true)
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(a.track_get_path(t)).ends_with(":Hips"):
			continue
		var n := a.track_get_key_count(t)
		if n == 0:
			continue
		var v0: Vector3 = a.track_get_key_value(t, 0)
		for k in n:
			var v: Vector3 = a.track_get_key_value(t, k)
			a.track_set_key_value(t, k, Vector3(v0.x, v.y, v0.z))


func _attach_props() -> void:
	if skeleton == null:
		return
	for section in AssetConfig.sections():
		if not String(section).begins_with("prop_"):
			continue
		if AssetConfig.get_value(section, "owner", "") != config_section:
			continue
		var ps := AssetConfig.load_resource(section, "model") as PackedScene
		if ps == null:
			continue
		var bone := String(AssetConfig.get_value(section, "bone", ""))
		if skeleton.find_bone(bone) < 0:
			push_warning("[Visual] prop %s: bone '%s' not found" % [section, bone])
			continue
		var att := BoneAttachment3D.new()
		att.name = "Attach_" + section
		att.bone_name = bone
		skeleton.add_child(att)
		var holder := Node3D.new()
		att.add_child(holder)
		var prop := ps.instantiate() as Node3D
		holder.add_child(prop)
		# offsets are in world metres / degrees, independent of the model's import scale
		var parent_scale := att.global_basis.get_scale().x
		var inv := 1.0 / maxf(parent_scale, 0.000001)
		holder.position = (AssetConfig.get_value(section, "offset_position", Vector3.ZERO) as Vector3) * inv
		holder.rotation_degrees = AssetConfig.get_value(section, "offset_rotation_deg", Vector3.ZERO)
		holder.scale = Vector3.ONE * float(AssetConfig.get_value(section, "size", 0.5)) * inv
		_apply_toon(prop)


func _apply_toon(root: Node) -> void:
	var cache := {}
	for n in _all_children(root):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			var tex: Texture2D = null
			var col := Color.WHITE
			if src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
				col = (src as BaseMaterial3D).albedo_color
			var key := [tex, col]
			if not cache.has(key):
				cache[key] = Game.make_toon_material(tex, col)
			mi.set_surface_override_material(s, cache[key])
		_geoms.append(mi)


func _all_children(n: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all_children(c))
	return out


func _find(n: Node, type_name: String) -> Node:
	for c in _all_children(n):
		if c.is_class(type_name):
			return c
	return null


# ================================================================ placeholder
func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	root.name = "Placeholder"
	if placeholder_kind == "monster":
		_build_monster(root)
	else:
		_build_hero(root)
	return root


func _part(root: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Game.make_toon_material(null, color)
	root.add_child(mi)
	_geoms.append(mi)
	return mi


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return m


## Chibi hero stand-in (~1.2 m). Forward is -Z.
func _build_hero(root: Node3D) -> void:
	var dark := Color(0.2, 0.18, 0.19)
	var tunic := Color(0.28, 0.25, 0.25)
	var skin := Color(0.98, 0.84, 0.75)
	var hair := Color(0.9, 0.9, 0.93)
	var red := Color(0.78, 0.2, 0.16)
	for sx in [-1.0, 1.0]:
		_part(root, _capsule(0.075, 0.32), Vector3(0.08 * sx, 0.16, 0), dark)
		_part(root, _capsule(0.06, 0.3), Vector3(0.24 * sx, 0.46, 0), tunic, Vector3(0, 0, 38 * sx))
		_part(root, _sphere(0.055), Vector3(0.33 * sx, 0.34, 0), skin)
	_part(root, _cyl(0.15, 0.23, 0.36), Vector3(0, 0.45, 0), tunic)
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.09
	scarf.outer_radius = 0.17
	_part(root, scarf, Vector3(0, 0.64, 0), red)
	_part(root, BoxMesh.new(), Vector3(-0.07, 0.5, 0.15), red, Vector3(10, 0, 0), Vector3(0.09, 0.25, 0.04))
	_part(root, _sphere(0.3), Vector3(0, 0.93, 0), skin)
	_part(root, _sphere(0.315), Vector3(0, 0.99, 0.06), hair, Vector3.ZERO, Vector3(1.0, 0.92, 1.0))
	for sx in [-1.0, 1.0]:
		_part(root, _sphere(0.05), Vector3(0.1 * sx, 0.9, -0.265), Color(0.62, 0.38, 0.1))


## Chibi cultist stand-in (~1.1 m). Forward is -Z.
func _build_monster(root: Node3D) -> void:
	var cloak := Color(0.25, 0.22, 0.23)
	var trim := Color(0.75, 0.2, 0.18)
	var bone := Color(0.95, 0.93, 0.88)
	for sx in [-1.0, 1.0]:
		_part(root, _capsule(0.07, 0.24), Vector3(0.08 * sx, 0.12, 0), cloak)
		_part(root, _sphere(0.06), Vector3(0.3 * sx, 0.36, -0.02), cloak)
	_part(root, _cyl(0.14, 0.33, 0.6), Vector3(0, 0.42, 0), cloak)
	_part(root, _sphere(0.31), Vector3(0, 0.88, 0.02), cloak, Vector3.ZERO, Vector3(1.0, 1.08, 1.0))
	_part(root, _sphere(0.22), Vector3(0, 0.86, -0.12), bone, Vector3.ZERO, Vector3(1.0, 1.0, 0.75))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.28
	_part(root, ring, Vector3(0, 0.88, -0.17), trim, Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		_part(root, _sphere(0.055), Vector3(0.08 * sx, 0.88, -0.27), Color(0.08, 0.06, 0.08))
