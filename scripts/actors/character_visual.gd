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
## Plays everything for rigged models: a locomotion blend (idle / walk / run, synced)
## plus two alternating one-shot "action" slots so actions crossfade into each other.
var tree: AnimationTree
var is_placeholder := true
var _geoms: Array[GeometryInstance3D] = []
var quickening_glow := 0.0
var _clips := {}  # logical name -> {clip, loop, start, end, impact, loco, ...}
var _current := &""
var _loco: AnimationNodeBlendSpace1D
var _mode_node: AnimationNodeTransition
var _act_nodes: Array[AnimationNodeAnimation] = []
var _slot := 1
var _in_loco := true
var _act_speed := 1.0
var _act_time := 0.0
var _act_len := 1.0
var _act_loop := false
var _loco_speed := 1.0
var _loco_pos := 0.0
## True after a seek/transition until AnimationTree (-10) has evaluated it on one physics tick.
var _tree_dirty := true
## True only while CharacterVisual itself put tree.active = false (so external tools like
## pose_baker.gd that disable tree.active manually are never re-enabled behind their back).
var _tree_sleeping := false
## Transitions blend from the pose that is on screen (a snapshot of the skeleton), not
## from the clip that was playing. So a new action in the middle of a blend, or a jump
## of the locomotion blend (the monster's idle <-> walk), never pops.
var _from_rot: Array[Quaternion] = []
var _from_pos: Array[Vector3] = []
var _xf_t := 0.0
var _xf_dur := 0.0
# hitbox geometry (see hitbox.gd)
var blade_base_local := Vector3.ZERO  ## in the weapon holder's space
var blade_tip_local := Vector3.ZERO
## The weapon's far end behind the grip (the pike's butt; a sword's pommel), holder space.
var butt_local := Vector3.ZERO
var weapon_holder: Node3D  ## holder node of the weapon prop (sword) in the hand, if any
var sheath_holder: Node3D  ## where the weapon rests when put away (on the back), if any
var weapon_prop: Node3D
var weapon_drawn := true
## The active weapon's prop section (assets.cfg), e.g. prop_sword or prop_pike.
var weapon_section := &""
## Every weapon prop this character carries: section -> [holder, prop, bone, blade base,
## blade tip, sheath holder, butt]. Only the active one (set_weapon) is shown.
var _weapons := {}
var _idle_node: AnimationNodeBlendTree
const OVER_CAPE := 0.075  ## metres further out for what rests on the back over a cape
## Bones the combat upper-body layer takes from the combat idle (legs and hips keep walking).
const UPPER_BODY_BONES := ["Spine01", "Spine", "neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
		"RightShoulder", "RightArm", "RightForeArm", "RightHand"]
var _upper_anim: AnimationNodeAnimation
var _upper_filter: AnimationNodeBlend2
var _solo := false
var twin_holder: Node3D
var twin_prop: Node3D
var back_pair: Array[Node3D] = []
var _over_cape := false
## The weapons that stand upright on his back: section -> [bone of the butt, place on it, bone the shaft leans on, place on it].
var _stands := {}
var _stand_off := 0.0  ## metres further out at his head: a helmet or a hat is thicker than his hair
var full_scale := Vector3.ZERO
var twins := false
var gear_look: GearLook  ## what he wears, once dress() was called

func fit_twins(enabled: bool) -> void:
	# the paired blades are always swords: the sword's own holder, prop and back mount, even
	# while another weapon (the Lancer's pike) is the one in use
	var sword: Array = _weapons.get(&"prop_sword", [])
	var holder: Node3D = sword[0] if not sword.is_empty() else weapon_holder
	var prop: Node3D = sword[1] if not sword.is_empty() else weapon_prop
	var sheath: Node3D = sword[5] if not sword.is_empty() else sheath_holder
	if holder == null: return
	if full_scale == Vector3.ZERO:
		full_scale = holder.scale
	twins = enabled
	holder.scale = full_scale * (0.8 if twins else 1.0)
	if twins and not twin_holder:
		twin_holder = Node3D.new()
		twin_holder.name = "OffhandSword"
		_shield_holder.get_parent().add_child(twin_holder)
		twin_holder.transform = holder.transform
		twin_holder.position.x = 0.0342 / absf(skeleton.global_basis.get_scale().x)
		twin_prop = prop.duplicate()
		twin_holder.add_child(twin_prop)
		# the copy flashes, fades and glows with the rest of him, on his back too
		for n in _all_children(twin_prop):
			if n is GeometryInstance3D:
				_geoms.append(n)
		# Both slots follow the animated spine. Stagger their depth at the crossing. The grips stand off his
		# back, below the hair and clear of his arms when he runs, and the blades lean in so that the tips
		# rest close to him (D212; tools/gear_art/fit_check.py).
		var mount := sheath.get_parent() as Node3D
		var scale_inv := 1.0 / maxf(absf(mount.global_basis.get_scale().x),0.00001)
		for sign_x in [1.0,-1.0]:
			var slot := Node3D.new()
			slot.name = "UpperBlade" if sign_x > 0 else "LowerBlade"
			mount.add_child(slot)
			slot.position = Vector3(0.192*sign_x,0.109,-0.218-0.019*sign_x-(OVER_CAPE if _over_cape else 0.0))*scale_inv
			slot.basis = Basis(Vector3.RIGHT,deg_to_rad(-8.0))*Basis(Vector3.BACK,deg_to_rad(141.0*sign_x))
			slot.scale = full_scale * 0.8
			back_pair.append(slot)
		if gear_look:
			gear_look.arm()
	_twin_look(prop, twins and weapon_drawn)
	if twin_holder:
		_twin_look(twin_prop, twins and weapon_drawn)
		twin_holder.visible = twins
		twin_prop.visible = twins
		if not twins and twin_prop.get_parent() != twin_holder:
			twin_prop.reparent(twin_holder,false)
	if gear_look:
		gear_look.held_changed()

## The drawn Duelist pair wears the twin-grip version of the sword (prop_sword `twin_model`, Astra 34);
## everyone else, and the swords on the back, keep the shared model. Both models share pivot and tip.
func _twin_look(prop: Node3D, on: bool) -> void:
	if prop == null:
		return
	var dual := prop.get_node_or_null("TwinLook") as Node3D
	if dual == null:
		if not on:
			return
		var own: String = prop.get_meta(&"model", "")
		var scene: PackedScene = _model(own + "_dual") if own != "" \
				else AssetConfig.load_resource(&"prop_sword", "twin_model") as PackedScene
		if scene == null:
			return
		dual = scene.instantiate() as Node3D
		dual.name = "TwinLook"
		prop.add_child(dual)
		_apply_toon(dual)
		if gear_look:
			gear_look.match_fx(dual)
			_glow_weapon()
			gear_look.apply_skin()
	var worn := prop.has_node("Look")  # the item's own model, over the config's
	for child in prop.get_children():
		if child != dual and child is Node3D:
			(child as Node3D).visible = not on and (child.name == "Look") == worn
	dual.visible = on


static var _aura: ShaderMaterial = _make_aura()
var _lit: Array[GeometryInstance3D] = []  # the weapons' meshes while Quickening lights them
static var _models := {}  ## kept, so a weapon worn before goes on without reading the disk
static var _asked := {}  ## those being read on a thread


static func _make_aura() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/weapon_aura.gdshader")
	return m


static func _model(model: String) -> PackedScene:
	if not _models.has(model):
		var file := "res://assets/props/%s/%s.glb" % [model, model]
		_models[model] = ResourceLoader.load_threaded_get(file) if _asked.erase(model) else load(file)
	return _models[model]


## Reads weapons ahead on a thread: the first time one was taken up, the game stood still for 20 to 80 ms.
static func fetch_models(models: Array) -> void:
	for model: String in models:
		var file := "res://assets/props/%s/%s.glb" % [model, model]
		if not _models.has(model) and not _asked.has(model) and ResourceLoader.exists(file) \
				and ResourceLoader.load_threaded_request(file) == OK:
			_asked[model] = true


## Gives a held prop another model of the same pivot, size and grip (assets/props/<model>), or with ""
## the one in assets.cfg. The blade that hits stays as it was measured: a weapon's look changes no reach.
func set_prop_model(prop: Node3D, model: String) -> void:
	if prop == null or prop.get_meta(&"model", "") == model:
		return
	if not prop.has_meta(&"first"):  # the config's own, put aside to come back to
		var first: Array[Node] = prop.get_children().filter(func(c: Node) -> bool: return c.name != "TwinLook" and c.name != "Look")
		prop.set_meta(&"first", first.map(func(c: Node) -> String: return String(c.name)))
	prop.set_meta(&"model", model)
	for c in prop.get_children():
		if c.name == "TwinLook" or c.name == "Look":
			for g in _all_children(c):
				_geoms.erase(g)
				if g is MeshInstance3D:
					g.mesh = null  # first, or the renderer asks for materials that are already gone
				_lit.erase(g)
			prop.remove_child(c)
			c.free()
	var look: Node3D = null
	if model != "":
		look = _model(model).instantiate() as Node3D
		look.name = "Look"
		if prop == twin_prop or prop == (_weapons.get(&"prop_sword", [null, null]) as Array)[1]:
			_model(model + "_dual")  # now, not at the first draw in a fight
		prop.add_child(look)
		_apply_toon(look)
		if gear_look:
			gear_look.match_fx(look)
			_glow_weapon()
	for c: String in prop.get_meta(&"first"):
		(prop.get_node(c) as Node3D).visible = look == null
	if twins and (prop == twin_prop or prop == (_weapons.get(&"prop_sword", [null, null]) as Array)[1]):
		_twin_look(prop, weapon_drawn)


func left_blade() -> PackedVector3Array:
	if not twins or not twin_holder: return PackedVector3Array()
	var xf := skeleton.global_transform * skeleton.get_bone_global_pose(_shield_bone) * twin_holder.transform
	return PackedVector3Array([xf * blade_base_local, xf * blade_tip_local])

var _gait_mode := -1

func gait_arms(enabled: bool) -> void:
	if _gait_mode == int(enabled): return
	_gait_mode = int(enabled)
	var walk := anim_player.get_animation("walk")
	for i in walk.get_track_count():
		var path := walk.track_get_path(i)
		if path.get_subname_count() and UPPER_BODY_BONES.has(String(path.get_subname(0))):
			_upper_filter.set_filter_path(path, not enabled)



func solo_arm(on: bool) -> void:
	_gait_mode = -1
	_solo = on
	if not _upper_filter or not anim_player.has_animation("walk"):
		return
	var walk := anim_player.get_animation("walk")
	for i in walk.get_track_count():
		var path := walk.track_get_path(i)
		if path.get_subname_count() > 0 and String(path.get_subname(0)) in ["LeftArm","LeftForeArm","LeftHand","LeftShoulder"]:
			_upper_filter.set_filter_path(path, not on)
	set_fist(not weapon_drawn)

var _idle_mix := 0.0
var _idle_mix_target := 0.0
var idle_fade_time := 0.25
var _weapon_bone := -1
var _shield_holder: Node3D
var shield_prop: Node3D
## False while the weapon slot is empty: the prop isn't drawn anywhere.
var weapon_shown := true
## False while the shield prop is put away (hidden), e.g. during a punch: fists only.
var shield_shown := true
var _shield_bone := -1
var _shield_radius := 0.2
var _shield_center_local := Vector3.ZERO
var _shield_normal_local := Vector3.ZERO  ## face direction, in the shield holder's space
var _hips := -1
var _head_end := -1
var _head := -1
var _hurt_radius := 0.3
var _hurt_below := 0.3
var _hurt_above := 0.02
var _hand_bones: Array[int] = []
## The other hand's hitbox bones (hand_hitbox_bones_left), for a punch thrown with it.
var _hand_bones_left: Array[int] = []
var _hand_radius := 0.12
var _hand_extend := 0.12


func _ready() -> void:
	# after the AnimationTree (-10) has posed the skeleton, before the actors' hit checks (0)
	process_physics_priority = -5
	set_process(false)  # only while a hit lights the edge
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


## Animation runs on the physics tick (the tree uses the physics callback), so the
## pose the hit checks read is exactly the pose of this tick, at any frame rate.
func _physics_process(delta: float) -> void:
	if tree == null:
		return
	_apply_pose_blend(delta)
	_apply_travel_twist()
	_apply_hit_lean(delta)
	_stand_weapon()
	if _idle_mix != _idle_mix_target:
		_idle_mix = move_toward(_idle_mix, _idle_mix_target, delta / maxf(idle_fade_time, 0.01))
		tree.set("parameters/loco/idle/mix/blend_amount", _idle_mix)
		tree.set("parameters/upper_blend/blend_amount", _idle_mix)
	_tree_dirty = false
	if _in_loco and gait_cycle > 0.0:
		_gait_phase = fposmod(_gait_phase + delta * _loco_speed / gait_cycle, 1.0)
	if _in_loco:
		_sync_tree_active()
		return
	_act_time += delta * _act_speed
	if _act_loop:
		_act_time = fposmod(_act_time, maxf(_act_len, 0.001))
	else:
		_act_time = minf(_act_time, _act_len)


## Wakes AnimationTree (if CharacterVisual put it to sleep) and visual physics ticking so a new
## pose, blend or seek evaluates on the next tick.
func _wake_tree() -> void:
	_tree_dirty = true
	if _tree_sleeping:
		_tree_sleeping = false
		if tree != null:
			tree.active = true
	if not is_physics_processing():
		set_physics_process(true)


## Puts AnimationTree and visual physics ticking to sleep while a standing locomotion pose is
## completely frozen (loco_speed == 0, no active crossfade or idle-mix fade, seek already evaluated).
func _sync_tree_active() -> void:
	if tree == null:
		return
	var frozen := _in_loco and _loco_speed == 0.0 and _xf_dur <= 0.0 and _idle_mix == _idle_mix_target and not _tree_dirty and _lean_time <= 0.0
	if frozen:
		if tree.active:
			tree.active = false
			_tree_sleeping = true
	elif _tree_sleeping:
		_tree_sleeping = false
		tree.active = true
	var need_phys := (_stands_now() and not frozen) or turns_hips or _lean_time > 0.0 or _tree_dirty or (not _in_loco) or _xf_dur > 0.0 or _idle_mix != _idle_mix_target
	if is_physics_processing() != need_phys:
		set_physics_process(need_phys)


# ================================================================ public API
## A hit lights his edge for tuning.flash_duration of real time: the freeze doesn't hold it.
func light_edge() -> void:
	_lit_us = Time.get_ticks_usec()
	set_flash(Game.tuning.flash_scale)


func _process(_delta: float) -> void:
	var gone := (Time.get_ticks_usec() - _lit_us) / 1_000_000.0 / maxf(Game.tuning.flash_duration, 0.01)
	set_flash(maxf(1.0 - gone, 0.0) * Game.tuning.flash_scale)


func set_flash(v: float) -> void:
	set_process(v > 0.0)
	for g in _geoms:
		g.set_instance_shader_parameter("flash", v)


## The blue light of Quickening (0 none, 1 full): on the weapon only, never on him (D183).
func set_quickening_glow(v: float) -> void:
	if v == quickening_glow:
		return
	var turned := (v > 0.0) != (quickening_glow > 0.0)
	quickening_glow = v
	if turned:
		_glow_weapon()
	else:
		for g in _lit:  # it breathes: every frame, so no searching
			g.set_instance_shader_parameter("quickening_glow", v)


## Finds the weapon's meshes again: when the glow starts or ends, and when a look changes meanwhile.
func _glow_weapon() -> void:
	_lit.clear()
	var props: Array[Node3D] = [twin_prop]
	for w: Array in _weapons.values():
		props.append(w[1])
	for prop in props:
		if prop == null:
			continue
		for g: GeometryInstance3D in prop.find_children("*", "GeometryInstance3D", true, false):
			g.set_instance_shader_parameter("quickening_glow", quickening_glow)
			g.material_overlay = _aura if quickening_glow > 0.0 else null
			_lit.append(g)


## The weapon's light on his body for a moment, behind the loading card: his weapon may not be out yet.
func lend_aura(on: bool) -> void:
	if not _geoms.is_empty():
		_geoms[0].material_overlay = _aura if on else null


static var _through := {}  # colour -> material
var _shown_through := false


## His edge shows in `color` where the hero stands in front of him (shaders/seen_through.gdshader). Not for the hero.
func show_through_hero(on: bool, color := Color.WHITE) -> void:
	if on == _shown_through:
		return
	_shown_through = on
	if on and not _through.has(color):
		var fill := ShaderMaterial.new()
		fill.shader = preload("res://shaders/seen_through.gdshader")
		fill.set_shader_parameter("color", Color(color, 0.25))
		var line := fill.duplicate() as ShaderMaterial
		line.set_shader_parameter("color", Color(color, 0.95))
		line.set_shader_parameter("grow", 0.028)
		line.render_priority = 1  # after the fill
		fill.next_pass = line
		_through[color] = fill
	for g in _geoms:
		g.material_overlay = _through[color] if on else null


## Dithers the model away (0 solid): the OTS camera does it when pushed into the hero.
func set_screen_door(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("screen_door", v)
	if gear_look:
		gear_look.fade_leaves()


func set_dissolve(v: float) -> void:
	for g in _geoms:
		g.set_instance_shader_parameter("dissolve", v)
	if gear_look:
		gear_look.fade_leaves()


## Shows the worn gear and looks: slot -> item id, as Equipment and Wardrobe hold them.
func dress(gear: Dictionary, looks: Dictionary, show_helmet := true) -> void:
	if skeleton == null:
		return
	if gear_look == null:
		gear_look = GearLook.new(self)
	gear_look.dress(gear, looks, show_helmet)


## The blade ribbon's colour: the worn weapon's own, or `otherwise`.
func trail_color(otherwise: Color, left := false) -> Color:
	return gear_look.trail(otherwise, left) if gear_look else otherwise


func has_anims() -> bool:
	return tree != null and not _clips.is_empty()


func has_clip(logical: StringName) -> bool:
	return _clips.has(logical) and anim_player != null and anim_player.has_animation(_clips[logical].clip)


func clip(logical: StringName) -> Dictionary:
	return _clips.get(logical, {})


## All animation names in the model (for the Movement Lab pickers).
func animation_names() -> PackedStringArray:
	return anim_player.get_animation_list() if anim_player else PackedStringArray()


## Plays a logical clip (see the clips table in assets.cfg).
## Clips with a "loco" position (idle 0, walk 1, run 2) go through the locomotion blend;
## everything else plays in an action slot. from < 0 = the clip's configured start.
## Re-playing the current clip with restart = false only updates the speed.
func play(logical: StringName, speed := 1.0, from := -1.0, blend := 0.08, restart := true) -> void:
	if not has_anims() or not has_clip(logical):
		return
	var c: Dictionary = _clips[logical]
	if c.has("loco"):
		locomote(float(c.loco), speed, blend)
		_current = logical
		return
	if logical == _current and not restart:
		set_speed(speed)
		return
	_current = logical
	_in_loco = false
	_slot = 1 - _slot
	var node := _act_nodes[_slot]
	node.animation = c.clip
	var a := anim_player.get_animation(c.clip)
	_act_len = a.length
	_act_loop = a.loop_mode != Animation.LOOP_NONE
	_act_time = c.get("start", 0.0) if from < 0.0 else from
	_act_speed = speed
	tree.set("parameters/act%d_speed/scale" % _slot, speed)
	tree.set("parameters/act%d_seek/seek_request" % _slot, _act_time)
	_begin_pose_blend(blend)
	_mode_node.xfade_time = 0.0
	tree.set("parameters/mode/transition_request", "act%d" % _slot)
	_wake_tree()


## Locomotion: blend position (0 idle, 1 walk, 2 run; fractions mix) and playback rate.
func locomote(blend_pos: float, speed := 1.0, blend := 0.15) -> void:
	if tree == null:
		return
	# setting off from standing (or out of an action straight into a walk): the walk
	# starts on the step that keeps a foot under the body (assets.cfg walk_start_phase)
	var setting_off := blend_pos > WALK_START_POS and (not _in_loco or _loco_pos <= WALK_START_POS)
	if setting_off and _walk_start_phase >= 0.0 and gait_cycle > 0.0:
		tree.set("parameters/loco_seek/seek_request", _walk_start_phase * gait_cycle)
		_gait_phase = _walk_start_phase
		_begin_pose_blend(minf(blend, _walk_start_blend) if _in_loco else blend)
	# a jump of the blend position (not the hero's smooth speed-driven changes) is blended
	elif not _in_loco or absf(blend_pos - _loco_pos) > 0.3:
		_begin_pose_blend(blend)
	var changed := (not _in_loco) or setting_off or _loco_pos != blend_pos or _loco_speed != speed
	_loco_pos = blend_pos
	# Sync walk+run timelines only while actually moving; at pure idle (0.0) skip evaluating walk/run.
	if _loco.sync != (blend_pos > 0.0):
		_loco.sync = blend_pos > 0.0
	tree.set("parameters/loco/blend_position", blend_pos)
	_loco_speed = speed
	tree.set("parameters/loco_speed/scale", speed)
	if not _in_loco:
		_in_loco = true
		_current = &"loco"
		_mode_node.xfade_time = 0.0
		tree.set("parameters/mode/transition_request", "loco")
	if changed or speed != 0.0:
		_wake_tree()


## Drops a running transition: the next tick shows the new pose as it is (a respawn).
func cancel_blend() -> void:
	_xf_dur = 0.0


## Starts blending from the pose the skeleton shows right now over `dur` seconds.
func _begin_pose_blend(dur: float) -> void:
	if skeleton == null or dur <= 0.0:
		return
	var n := skeleton.get_bone_count()
	_from_rot.resize(n)
	_from_pos.resize(n)
	for i in n:
		_from_rot[i] = skeleton.get_bone_pose_rotation(i)
		_from_pos[i] = skeleton.get_bone_pose_position(i)
	for b: int in _untwisted:  # the twist is added on top of the blend, so blend without it
		_from_rot[b] = _untwisted[b]
	_xf_t = 0.0
	_xf_dur = dur


## Stepping back while facing forward: walk and run play as `<clip>_back`, the same clips baked in
## reverse (tools/clip_baker.gd; a negative rate or the node's own backward mode breaks the feet
## in a synced blend). Blended from the pose shown now. No-op without those clips.
var _walk_back := false
var _gait_phase := 0.0  ## 0-1 through the stride; kept only while this node ticks (turns_hips)


func can_walk_backward() -> bool:
	return has_clip(&"walk") and anim_player.has_animation(String(_clips[&"walk"].clip) + "_back")


func walks_backward() -> bool:
	return _walk_back


func set_walk_backward(on: bool, blend := 0.15) -> void:
	if on == _walk_back or _loco == null:
		return
	var names := []
	for point in [1, 2]:
		var now := String((_loco.get_blend_point_node(point) as AnimationNodeAnimation).animation).trim_suffix("_back")
		names.append(now + ("_back" if on else ""))
		if not anim_player.has_animation(names[-1]):
			return
	for point in [1, 2]:
		(_loco.get_blend_point_node(point) as AnimationNodeAnimation).animation = names[point - 1]
	_walk_back = on
	_sync_gait()
	# the same moment of the stride, seen from the other end
	_gait_phase = 1.0 - _gait_phase
	tree.set("parameters/loco_seek/seek_request", _gait_phase * gait_cycle)
	_begin_pose_blend(blend)
	_wake_tree()


## Walking one way while facing another (Shiori keeps her eyes on the hero): the hips and legs
## turn `yaw` radians toward the way she goes, and the spine turns back so the chest and head
## still face the actor's front. 0 = off. Only for a character whose tree never sleeps (its
## idle plays on), because the pose is rebuilt every tick.
const TWIST_BACK := {"Spine02": 0.4, "Spine01": 0.25, "Spine": 0.2, "neck": 0.1, "Head": 0.05}
var travel_twist := 0.0
## How much of that turn the chest goes along with (0 = none). The head never does.
var twist_keep := 0.0
## Set by an actor that uses travel_twist: keeps this node ticking while it walks.
var turns_hips := false
var _twist_bones := {}  # bone -> its share of TWIST_BACK
var _untwisted := {}  # bone -> its rotation this tick before the twist


func _apply_travel_twist() -> void:
	_untwisted.clear()
	if absf(travel_twist) < 0.001 or skeleton == null or _hips < 0:
		return
	_turn_bone_yaw(_hips, travel_twist)
	if twist_keep > 0.0:  # and the hips' sway with them, or it slides the planted foot
		var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
		var rest := skeleton.get_bone_rest(_hips).origin
		skeleton.set_bone_pose_position(_hips, rest + (skeleton.get_bone_pose_position(_hips) - rest).rotated(up, travel_twist))
	if _twist_bones.is_empty():
		for bone: String in TWIST_BACK:
			_twist_bones[skeleton.find_bone(bone)] = float(TWIST_BACK[bone])
		_twist_bones.erase(-1)
	for b: int in _twist_bones:
		_turn_bone_yaw(b, -travel_twist * float(_twist_bones[b]) * (1.0 - twist_keep))
	if twist_keep > 0.0 and _head >= 0:
		_turn_bone_yaw(_head, -travel_twist * twist_keep)


## Turns a bone (and what hangs on it) about the world's up axis.
func _turn_bone_yaw(b: int, yaw: float) -> void:
	_turn_bone(b, _axis_at(b, (skeleton.global_basis.inverse() * Vector3.UP).normalized()), yaw)


## An axis of the skeleton's space, as the bone's parent sees it.
func _axis_at(b: int, axis: Vector3) -> Vector3:
	var parent := skeleton.get_bone_parent(b)
	return axis if parent < 0 else (skeleton.get_bone_global_pose(parent).basis.inverse() * axis).normalized()


func _turn_bone(b: int, axis: Vector3, angle: float) -> void:
	var r := skeleton.get_bone_pose_rotation(b)
	if not _untwisted.has(b):
		_untwisted[b] = r
	skeleton.set_bone_pose_rotation(b, Quaternion(axis, angle) * r)


## A blow bends the body away from where it came from, on top of whatever clip plays: at once by a
## part of `deg` (the frame that hit stop holds), then all of it, then back with a small overswing.
## The feet stay. The head follows a moment later and keeps a little more upright than the chest.
const LEAN := {"Spine02": 0.55, "Spine01": 0.3, "Spine": 0.15}
const LEAN_START := 0.35  ## share of the lean shown on the tick of the hit
const LEAN_PEAK := 0.065  ## seconds until the full lean
const LEAN_HEAD_LAG := 0.05  ## seconds the head trails the chest
var _lean_axis := Vector3.ZERO
var _lean := 0.0  ## radians at the peak
var _lean_t := 0.0
var _lean_time := 0.0  ## length of the running lean, 0 = none
var _lean_bones := {}
var _lean_head := -1


func hit_lean(dir: Vector3, deg: float, time := 0.55) -> void:
	dir.y = 0.0
	if skeleton == null or dir.length_squared() < 0.0001:
		return
	if _lean_bones.is_empty():
		for bone: String in LEAN:
			_lean_bones[skeleton.find_bone(bone)] = float(LEAN[bone])
		_lean_bones.erase(-1)
		_lean_head = skeleton.find_bone("Head")
	_lean_axis = Vector3.UP.cross(dir.normalized())
	_lean = deg_to_rad(deg)
	_lean_t = 0.0
	_lean_time = time
	_wake_tree()


## Drops a running lean on the spot (the next pose blend starts from the leaning body).
func end_lean() -> void:
	_lean_time = 0.0


func _lean_at(t: float) -> float:
	if t < 0.0:
		return 0.0
	if t < LEAN_PEAK:
		return _lean * lerpf(LEAN_START, 1.0, t / LEAN_PEAK)
	var v := clampf((t - LEAN_PEAK) / maxf(_lean_time - LEAN_PEAK, 0.01), 0.0, 1.0)
	return _lean * cos(v * PI * 1.1) * (1.0 - v)


func _apply_hit_lean(delta: float) -> void:
	if _lean_time <= 0.0:
		return
	var angle := _lean_at(_lean_t)
	# All turns share one axis, so a turned parent sees it just as before: read every bone's axis
	# first, then turn them. Reading after each turn would recompute the skeleton every time.
	var axis := (skeleton.global_basis.inverse() * _lean_axis).normalized()
	var axes := {}
	for b: int in _lean_bones:
		axes[b] = _axis_at(b, axis)
	var head_axis := _axis_at(_lean_head, axis) if _lean_head >= 0 else axis
	for b: int in _lean_bones:
		_turn_bone(b, axes[b], angle * float(_lean_bones[b]))
	if _lean_head >= 0:
		_turn_bone(_lean_head, head_axis, (_lean_at(_lean_t - LEAN_HEAD_LAG) - angle) * 0.35 - angle * 0.35)
	_lean_t += delta
	if _lean_t >= _lean_time:
		_lean_time = 0.0


## Runs after the AnimationTree has posed the skeleton for this tick: mixes the snapshot
## into it while a blend is running.
func _apply_pose_blend(delta: float) -> void:
	if _xf_dur <= 0.0 or skeleton == null:
		return
	_xf_t += delta
	var w := clampf(_xf_t / _xf_dur, 0.0, 1.0)
	if w >= 1.0:
		_xf_dur = 0.0
		return
	w = w * w * (3.0 - 2.0 * w)
	for i in mini(skeleton.get_bone_count(), _from_rot.size()):
		skeleton.set_bone_pose_rotation(i, _from_rot[i].slerp(skeleton.get_bone_pose_rotation(i), w))
		skeleton.set_bone_pose_position(i, _from_pos[i].lerp(skeleton.get_bone_pose_position(i), w))


## Swaps the animation used at a locomotion point (0 idle, 1 walk, 2 run).
## Point 0 is the calm idle; the combat idle is set with set_combat_idle_clip.
func set_loco_clip(point: int, anim_name: String) -> void:
	if _loco == null or not anim_player.has_animation(anim_name):
		return
	if point > 0 and _walk_back and anim_player.has_animation(anim_name + "_back"):
		anim_name += "_back"
	var a := anim_player.get_animation(anim_name)
	a.loop_mode = Animation.LOOP_LINEAR
	_strip_root_motion(a)
	if point == 0:
		(_idle_node.get_node(&"calm") as AnimationNodeAnimation).animation = anim_name
		_wake_tree()
		return
	(_loco.get_blend_point_node(point) as AnimationNodeAnimation).animation = anim_name
	_sync_gait()
	_wake_tree()


## The idle used in the combat stance (blended with the calm idle by set_combat_idle).
func set_combat_idle_clip(anim_name: String) -> void:
	if _idle_node == null or not anim_player.has_animation(anim_name):
		return
	var a := anim_player.get_animation(anim_name)
	a.loop_mode = Animation.LOOP_LINEAR
	_strip_root_motion(a)
	(_idle_node.get_node(&"combat") as AnimationNodeAnimation).animation = anim_name
	if _upper_anim:
		_upper_anim.animation = anim_name
	_wake_tree()


## Fades the idle between calm (false) and the combat stance (true) over idle_fade_time.
func set_combat_idle(on: bool, instant := false) -> void:
	_idle_mix_target = 1.0 if on else 0.0
	if instant and tree:
		_idle_mix = _idle_mix_target
		tree.set("parameters/loco/idle/mix/blend_amount", _idle_mix)
		tree.set("parameters/upper_blend/blend_amount", _idle_mix)
		_wake_tree()
	elif _idle_mix != _idle_mix_target:
		_wake_tree()


## 0 = calm idle, 1 = combat idle (mid-fade in between).
func idle_mix() -> float:
	return _idle_mix


## Moves the weapon prop between the hand (drawn) and its sheath on the back.
func set_weapon_drawn(drawn: bool) -> void:
	weapon_drawn = drawn
	set_fist(not drawn)
	if weapon_prop == null or sheath_holder == null:
		return
	# only the sword is ever one of a pair: a class switch picks the pike up while `twins` is still on,
	# and dressing it as a twin blade left a sword in the Guardian's hand
	var paired := twins and weapon_section == &"prop_sword"
	var to := weapon_holder if drawn else (back_pair[0] if paired else sheath_holder)
	if paired:
		_twin_look(weapon_prop, drawn)
		_twin_look(twin_prop, drawn)
		var offhand := twin_holder if drawn else back_pair[1]
		if twin_prop.get_parent() != offhand:
			twin_prop.reparent(offhand,false)
	if weapon_prop.get_parent() != to:
		weapon_prop.get_parent().remove_child(weapon_prop)
		to.add_child(weapon_prop)
	if _stands_now():
		_stand_weapon()
		set_physics_process(true)  # it follows his head from now on


## What rests on the back lies on top of a cape, so it sits further out while he wears one.
func carry_over_cape(on: bool) -> void:
	if on == _over_cape:
		return
	_over_cape = on
	var slots: Array[Node3D] = back_pair.duplicate()
	for section: StringName in _weapons:
		if _weapons[section][5] != null and not _stands.has(section):
			slots.append(_weapons[section][5])
	for slot in slots:
		var unit := 1.0 / maxf((slot.get_parent() as Node3D).global_basis.get_scale().x, 0.000001)
		slot.position.z += (-OVER_CAPE if on else OVER_CAPE) * unit
	_stand_weapon()


## What he wears on his head reaches this far behind his hair (GearLook.BEHIND_HAIR).
func stand_off(metres: float) -> void:
	_stand_off = metres
	_stand_weapon()


func _stands_now() -> bool:
	return not weapon_drawn and _stands.has(weapon_section)


## A pike stands upright on his back: its butt against the small of his back, its shaft against the back of his head
## (D221). No single bone could hold it so: when he runs, his head moves 10 cm against his back.
func _stand_weapon() -> void:
	if not _stands_now():
		return
	var st: Array = _stands[weapon_section]
	var butt: Vector3 = st[1]
	var rest: Vector3 = st[3]
	if _over_cape:
		butt.z -= OVER_CAPE
	rest.z -= _stand_off
	var unit := 1.0 / maxf(skeleton.global_basis.get_scale().x, 0.000001)
	var low := butt * unit
	var head := skeleton.get_bone_global_pose(st[0]).affine_inverse() * skeleton.get_bone_global_pose(st[2])
	var up := (head * (rest * unit) - low).normalized()
	var out := (Vector3.BACK - up * up.z).normalized()
	var turned := Basis(up.cross(out), up, out).scaled_local(sheath_holder.scale)
	sheath_holder.transform = Transform3D(turned, low - turned * butt_local)


## Shows or hides the weapon prop, in the hand and on the back alike.
func set_weapon_shown(on: bool) -> void:
	weapon_shown = on
	if weapon_prop:
		weapon_prop.visible = on
	if gear_look:
		gear_look.held_changed()


## Makes another of the character's weapon props (an assets.cfg prop_* section) the one in
## use: in the hand or on the back as the current one was, shown if weapons are shown. The
## blade line (hitbox, trail) follows. False if there is no such weapon.
func set_weapon(section: StringName) -> bool:
	if not _weapons.has(section):
		return false
	if section == weapon_section:
		return true
	if weapon_prop:
		weapon_prop.visible = false
		if weapon_prop.get_parent() != weapon_holder:  # park it in its own hand holder
			weapon_prop.get_parent().remove_child(weapon_prop)
			weapon_holder.add_child(weapon_prop)
	var w: Array = _weapons[section]
	weapon_section = section
	weapon_holder = w[0]
	weapon_prop = w[1]
	_weapon_bone = w[2]
	blade_base_local = w[3]
	blade_tip_local = w[4]
	sheath_holder = w[5]
	butt_local = w[6]
	set_weapon_drawn(weapon_drawn)
	set_weapon_shown(weapon_shown)
	return true


## Shows or hides the shield prop (the punches are fists only). Hidden, it also has no
## hit disc. No-op for a character without a shield.
func set_shield_shown(on: bool) -> void:
	if on == shield_shown:
		return
	shield_shown = on
	if _shield_holder:
		_shield_holder.visible = on
	if gear_look:
		gear_look.held_changed()


## Jumps the current action clip to `t` seconds (e.g. holding the block pose).
func seek_action(t: float) -> void:
	if tree == null or _in_loco:
		return
	_act_time = t
	tree.set("parameters/act%d_seek/seek_request" % _slot, t)
	_wake_tree()


## Walk and run play on one shared cycle length (each stretched to it) and start offset
## by their foot phase (assets.cfg loco_phase), so any blend of the two (a jog) keeps
## the feet in step instead of shuffling.
var gait_cycle := 0.0
var _gait_scale := [1.0, 1.0, 1.0]
## Where in the walk cycle (0-1) a walk from standing starts: assets.cfg walk_start_phase,
## a phase with one foot planted under the hips and the other already lifting, so the
## planted foot stays put as the body moves off instead of the standing pose's feet
## sliding along (QA: 0.4-0.7 m slides on setting off). -1 = off (the cycle runs on).
var _walk_start_phase := -1.0
var _footfall_phase := 0.0  ## where in the cycle the left foot is furthest forward (loco_phase)
const WALK_START_POS := 0.05  ## loco blend position under which the character is standing
const WALK_START_BLEND := 0.1  ## seconds: standing pose -> first step (assets.cfg walk_start_blend)
var _walk_start_blend := WALK_START_BLEND
var _lit_us := 0  ## when light_edge() last lit it


func _sync_gait() -> void:
	var w := _loco.get_blend_point_node(1) as AnimationNodeAnimation
	var r := _loco.get_blend_point_node(2) as AnimationNodeAnimation
	if not anim_player.has_animation(w.animation) or not anim_player.has_animation(r.animation):
		return
	var wl := anim_player.get_animation(w.animation).length
	var rl := anim_player.get_animation(r.animation).length
	gait_cycle = (wl + rl) * 0.5
	_walk_start_phase = float(AssetConfig.get_value(config_section, "walk_start_phase", -1.0))
	_walk_start_blend = float(AssetConfig.get_value(config_section, "walk_start_blend", WALK_START_BLEND))
	var phases: Dictionary = AssetConfig.get_value(config_section, "loco_phase", {})
	var wp: float = phases.get(String(w.animation).trim_suffix("_back"), 0.0)
	var rp: float = phases.get(String(r.animation).trim_suffix("_back"), wp)
	if _walk_back:  # the same stride from its other end
		wp = 1.0 - wp
		rp = 1.0 - rp
		if _walk_start_phase >= 0.0:
			_walk_start_phase = 1.0 - _walk_start_phase
	_footfall_phase = wp
	_gait_scale = [1.0, wl / gait_cycle, rl / gait_cycle]
	for e in [[w, wl, 0.0], [r, rl, fposmod(rp - wp, 1.0)]]:
		var an: AnimationNodeAnimation = e[0]
		an.use_custom_timeline = true
		an.timeline_length = gait_cycle
		an.stretch_time_scale = true
		an.loop_mode = Animation.LOOP_LINEAR
		an.start_offset = float(e[2]) * float(e[1])


## 0 or 1: which half of the stride the feet are in. It changes as a foot comes down.
## Counted only while turns_hips is on.
func stride_half() -> int:
	return int(fposmod(_gait_phase - _footfall_phase, 1.0) * 2.0)


## How much faster than its natural rate a locomotion point's clip plays at loco speed 1
## (walk and run are stretched to the shared gait cycle).
func gait_scale(point: int) -> float:
	return _gait_scale[point]


## Points a logical clip at another animation (e.g. the dash clip chosen in the Lab).
func override_clip(logical: StringName, anim_name: String, extra := {}) -> void:
	if anim_player == null or not anim_player.has_animation(anim_name):
		return
	var c: Dictionary = (_clips.get(logical, {}) as Dictionary).duplicate()
	c.clip = anim_name
	c.merge(extra, true)
	_clips[logical] = c
	_strip_root_motion(anim_player.get_animation(anim_name))


func set_speed(speed: float) -> void:
	if tree == null:
		return
	if _in_loco:
		if _loco_speed == speed:
			return
		_loco_speed = speed
		tree.set("parameters/loco_speed/scale", speed)
		if speed != 0.0:
			_wake_tree()
		else:
			_sync_tree_active()
	else:
		if _act_speed == speed:
			return
		_act_speed = speed
		tree.set("parameters/act%d_speed/scale" % _slot, speed)
		_wake_tree()


## Puts the locomotion cycle back on its first frame, blended from the pose shown now.
func rewind_loco(blend := 0.25) -> void:
	if tree == null:
		return
	tree.set("parameters/loco_seek/seek_request", 0.0)
	_begin_pose_blend(blend)
	_wake_tree()


## Seconds into the current action clip (0 while in locomotion).
func current_time() -> float:
	return 0.0 if _in_loco else _act_time


func current_clip() -> StringName:
	return _current


func loco_speed() -> float:
	return _loco_speed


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


# ================================================================ bones (hitboxes)
## World position of a bone in the current pose (null-safe: returns the actor origin).
func bone_world(bone_name: String) -> Vector3:
	if skeleton == null:
		return global_position
	var b := skeleton.find_bone(bone_name)
	if b < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(b).origin


## Body hurtbox in world space: [bottom, top, radius]. A capsule from just below the
## Hips bone to just above head_end, so it leans, ducks and falls with the animation.
## Placeholders: an upright capsule over `origin` with `fallback_radius`.
func hurt_capsule(origin: Vector3, fallback_radius: float) -> Array:
	if skeleton == null or _hips < 0 or _head_end < 0:
		return [origin + Vector3(0, fallback_radius, 0), origin + Vector3(0, 1.1 - fallback_radius, 0), fallback_radius]
	var xf := skeleton.global_transform
	var hips := xf * skeleton.get_bone_global_pose(_hips).origin
	var head := xf * skeleton.get_bone_global_pose(_head_end).origin
	var bottom := hips - Vector3(0, _hurt_below, 0)
	bottom.y = maxf(bottom.y, origin.y + _hurt_radius * 0.6)
	return [bottom, head + (head - hips).normalized() * _hurt_above, _hurt_radius]


## The shield as a flat disc in world space: [centre, face direction, radius], or []
## when the character has none or it is hidden (set_shield_shown).
func shield_disc() -> Array:
	if _shield_holder == null or _shield_bone < 0 or not shield_shown:
		return []
	var xf := skeleton.global_transform * skeleton.get_bone_global_pose(_shield_bone) * _shield_holder.transform
	return [xf * _shield_center_local, (xf.basis * _shield_normal_local).normalized(), _shield_radius]


## AABB of every mesh under `prop`, in `space` coordinates.
func _local_aabb(prop: Node3D, space: Node3D) -> AABB:
	var inv := space.global_transform.affine_inverse()
	var out := AABB()
	var first := true
	for n in _all_children(prop):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var box: AABB = (inv * mi.global_transform) * mi.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## Hand hitbox (monster swipe, hero punch) in world space: [from, to, radius], or empty if
## not configured. left = the hand_hitbox_bones_left pair (a punch thrown with the left).
func hand_segment(left := false) -> Array:
	var bones := _hand_bones_left if left else _hand_bones
	if skeleton == null or bones.size() < 2:
		return []
	var xf := skeleton.global_transform
	var a := xf * skeleton.get_bone_global_pose(bones[0]).origin
	var b := xf * skeleton.get_bone_global_pose(bones[1]).origin
	return [a, b + (b - a).normalized() * _hand_extend, _hand_radius]


## Weapon blade segment in world space for the current pose: [base, tip].
## Computed from the hand bone pose (not the attachment node), so it is never a frame late.
func blade_world() -> PackedVector3Array:
	if weapon_holder == null or _weapon_bone < 0:
		return PackedVector3Array()
	var xf := skeleton.global_transform * skeleton.get_bone_global_pose(_weapon_bone) * weapon_holder.transform
	return PackedVector3Array([xf * blade_base_local, xf * blade_tip_local])


## The weapon's butt end (behind the hand) in world space for the current pose.
func butt_world() -> Vector3:
	if weapon_holder == null or _weapon_bone < 0:
		return Vector3.ZERO
	return skeleton.global_transform * skeleton.get_bone_global_pose(_weapon_bone) * weapon_holder.transform * butt_local


## The sword's blade where the sword really is: in the hand (= blade_world()) or, put
## away, on its sheath. [base, tip] in world space; empty without a weapon.
func sword_world() -> PackedVector3Array:
	if weapon_drawn or weapon_prop == null or sheath_holder == null:
		return blade_world()
	var att := sheath_holder.get_parent() as BoneAttachment3D
	var b := skeleton.find_bone(att.bone_name) if att else -1
	if b < 0:
		return PackedVector3Array()
	var xf := skeleton.global_transform * skeleton.get_bone_global_pose(b) * (back_pair[0] if twins else sheath_holder).transform
	return PackedVector3Array([xf * blade_base_local, xf * blade_tip_local])


# ================================================================ model setup
func _setup_model() -> void:
	skeleton = _find(model_root, "Skeleton3D") as Skeleton3D
	anim_player = _find(model_root, "AnimationPlayer") as AnimationPlayer
	_curl_hands()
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
	_setup_hitbox_bones()


## The model's hands are open and have no finger bones: the sword's grip went straight
## through the flat fingers (sword QA). So the mesh itself is closed here, once, at load
## (assets.cfg <section> hand_curl, per hand bone, metres in that bone's own space; its
## y runs from the wrist out along the fingers):
##   knuckle  where the fingers start (y)
##   palm     the side the palm faces (+1 / -1: that way along the bone's x)
##   grip     radius the fingers' middle wraps around (the sword's grip plus half a finger;
##            0 = keep the hand open)
##   fist     radius of the empty hand's fist (the mesh swapped in by set_fist)
##   depth    half a finger's thickness, a little over: deeper on the palm side is thumb or pad (0.008)
## Verts on the palm side of the finger plate (the thumb, the palm's pad) are not wrapped;
## anything of the hand inside the grip is pushed out to its surface.
## The fingers wrap around an axis along the bone's z (across the palm), on the palm side.
## (Two meshes, not a blend shape: blend shapes on this skinned mesh did not show in the
## Compatibility renderer.)
var _hand_meshes := []  # [MeshInstance3D, grip mesh, fist mesh]


func _curl_hands() -> void:
	var curl: Dictionary = AssetConfig.get_value(config_section, "hand_curl", {})
	if curl.is_empty() or skeleton == null:
		return
	# metres -> the mesh's own units (the skeleton is scaled inside the model, cm for Meshy)
	var u := 1.0 / maxf((model_root.global_basis.inverse() * skeleton.global_basis).get_scale().x, 0.000001)
	for n in _all_children(model_root):
		var mi := n as MeshInstance3D
		if mi == null or mi.skin == null or not (mi.mesh is ArrayMesh):
			continue
		var src := mi.mesh as ArrayMesh
		var meshes := [ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new()]
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var grip := [arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL]]
			var fist := grip.duplicate()
			var twin := grip.duplicate()
			var solo := grip.duplicate()
			var stowed := grip.duplicate()
			for hand: String in curl:
				var c: Dictionary = curl[hand]
				twin = _curl_one(mi.skin, arr, hand, c, u, 0.032, twin[0], twin[1])
				var radius := 0.073 if hand == "LeftHand" else float(c.get("grip", 0.0))
				solo = _curl_one(mi.skin, arr, hand, c, u, radius, solo[0], solo[1])
				stowed = _curl_one(mi.skin, arr, hand, c, u, 0.073, stowed[0], stowed[1])
				grip = _curl_one(mi.skin, arr, hand, c, u, float(c.get("grip", 0.0)), grip[0], grip[1])
				fist = _curl_one(mi.skin, arr, hand, c, u, float(c.get("fist", 0.0)), fist[0], fist[1])
			arr[Mesh.ARRAY_TANGENT] = null  # the toon shader uses no normal map
			var flags := src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			var variants := [grip, fist, solo, stowed, twin]
			for k in 5:
				arr[Mesh.ARRAY_VERTEX] = variants[k][0]
				arr[Mesh.ARRAY_NORMAL] = variants[k][1]
				var m: ArrayMesh = meshes[k]
				m.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, flags)
				m.surface_set_material(s, src.surface_get_material(s))
				m.surface_set_name(s, src.surface_get_name(s))
		_hand_meshes.append([mi, meshes[0], meshes[1], meshes[2], meshes[3], meshes[4]])
	set_fist(not weapon_drawn)


## One hand closed around a grip of radius r (metres): returns [verts, normals].
func _curl_one(skin: Skin, arr: Array, hand: String, cfg: Dictionary, u: float, r_m: float,
		in_v: PackedVector3Array, in_n: PackedVector3Array) -> Array:
	var out_v := in_v.duplicate()
	var out_n := in_n.duplicate()
	var bone := skeleton.find_bone(hand)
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
	var depth := float(cfg.get("depth", 0.008)) * u  # deeper than this on the palm side: not a finger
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


## Closes the empty hands into fists (the hand_curl "fist" shape) or opens them around the
## sword's grip. Follows set_weapon_drawn.
func set_fist(on: bool) -> void:
	for e in _hand_meshes:
		var mi: MeshInstance3D = e[0]
		var m: Mesh = (e[4] if on else e[3]) if _solo else (e[2] if on else e[1])
		if twins: m = e[4] if on else e[5]
		if mi.mesh != m:
			mi.mesh = m


func _setup_hitbox_bones() -> void:
	if skeleton == null:
		return
	_hips = skeleton.find_bone("Hips")
	_head = skeleton.find_bone("Head")
	_head_end = skeleton.find_bone("head_end")
	if _head_end < 0:
		_head_end = skeleton.find_bone("Head")
	_hurt_radius = float(AssetConfig.get_value(config_section, "hurt_radius", 0.3))
	_hurt_below = float(AssetConfig.get_value(config_section, "hurt_below_hips", 0.3))
	_hurt_above = float(AssetConfig.get_value(config_section, "hurt_above_head", 0.02))
	var hb: Variant = AssetConfig.get_value(config_section, "hand_hitbox_bones", [])
	for bn in hb:
		var b := skeleton.find_bone(String(bn))
		if b >= 0:
			_hand_bones.append(b)
	for bn in AssetConfig.get_value(config_section, "hand_hitbox_bones_left", []):
		var b := skeleton.find_bone(String(bn))
		if b >= 0:
			_hand_bones_left.append(b)
	_hand_radius = float(AssetConfig.get_value(config_section, "hand_hitbox_radius", 0.12))
	_hand_extend = float(AssetConfig.get_value(config_section, "hand_hitbox_extend", 0.12))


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
	_merge_extra_anims()
	var table: Variant = AssetConfig.get_value(config_section, "clips", {})
	if typeof(table) != TYPE_DICTIONARY:
		return
	_clips = table.duplicate(true)
	for logical in _clips:
		var c: Dictionary = _clips[logical]
		if not anim_player.has_animation(c.clip):
			push_warning("[Visual] %s: clip '%s' not in model (logical '%s')" % [config_section, c.clip, logical])
			continue
		var a := anim_player.get_animation(c.clip)
		a.loop_mode = Animation.LOOP_LINEAR if c.get("loop", false) else Animation.LOOP_NONE
		_strip_root_motion(a)
	_build_tree()


## Hand-made clips baked by tools/pose_baker.gd (`extra_anims` in assets.cfg) join the
## model's own clips, so every system treats them the same.
func _merge_extra_anims() -> void:
	var path: String = AssetConfig.get_value(config_section, "extra_anims", "")
	if path == "" or not ResourceLoader.exists(path):
		return
	var extra := load(path) as AnimationLibrary
	var main := anim_player.get_animation_library(&"")
	if extra == null or main == null:
		return
	for n in extra.get_animation_list():
		if main.has_animation(n):
			main.remove_animation(n)
		main.add_animation(n, extra.get_animation(n))
func _build_tree() -> void:
	var bt := AnimationNodeBlendTree.new()
	_loco = AnimationNodeBlendSpace1D.new()
	_loco.min_space = 0.0
	_loco.max_space = 2.0
	_loco.sync = true
	var pts := [&"idle", &"walk", &"run"]
	for i in 3:
		var an := AnimationNodeAnimation.new()
		var logical: StringName = pts[i]
		if not has_clip(logical):  # fall back to the nearest clip that exists
			logical = &"walk" if has_clip(&"walk") else &"idle"
		an.animation = _clips[logical].clip if has_clip(logical) else ""
		if i == 0:
			# idle = calm idle <-> combat-stance idle (Blend2 "mix")
			_idle_node = AnimationNodeBlendTree.new()
			var combat := AnimationNodeAnimation.new()
			combat.animation = an.animation
			_idle_node.add_node(&"calm", an, Vector2(0, 0))
			_idle_node.add_node(&"combat", combat, Vector2(0, 150))
			_idle_node.add_node(&"mix", AnimationNodeBlend2.new(), Vector2(200, 0))
			_idle_node.connect_node(&"mix", 0, &"calm")
			_idle_node.connect_node(&"mix", 1, &"combat")
			_idle_node.connect_node(&"output", 0, &"mix")
			_loco.add_blend_point(_idle_node, 0.0, -1, pts[0])
			continue
		_loco.add_blend_point(an, float(i), -1, pts[i])
	_sync_gait()
	bt.add_node(&"loco", _loco, Vector2(0, 0))
	bt.add_node(&"loco_seek", AnimationNodeTimeSeek.new(), Vector2(100, 0))
	bt.add_node(&"loco_speed", AnimationNodeTimeScale.new(), Vector2(200, 0))
	bt.connect_node(&"loco_seek", 0, &"loco")
	bt.connect_node(&"loco_speed", 0, &"loco_seek")
	# combat upper body: while the combat stance is on, the spine, arms and head come from
	# the combat idle (sword held ready) and only the legs and hips walk / run
	_upper_anim = AnimationNodeAnimation.new()
	_upper_anim.animation = (_idle_node.get_node(&"combat") as AnimationNodeAnimation).animation
	var upper_blend := AnimationNodeBlend2.new()
	upper_blend.filter_enabled = true
	_upper_filter = upper_blend
	var ref_name: String = _clips[&"walk"].clip if has_clip(&"walk") else ""
	if ref_name != "" and anim_player.has_animation(ref_name):
		var ref := anim_player.get_animation(ref_name)
		for tr in ref.get_track_count():
			var path := ref.track_get_path(tr)
			if path.get_subname_count() > 0 and UPPER_BODY_BONES.has(String(path.get_subname(0))):
				upper_blend.set_filter_path(path, true)
	bt.add_node(&"upper", _upper_anim, Vector2(200, -150))
	bt.add_node(&"upper_blend", upper_blend, Vector2(400, 0))
	bt.connect_node(&"upper_blend", 0, &"loco_speed")
	bt.connect_node(&"upper_blend", 1, &"upper")
	_mode_node = AnimationNodeTransition.new()
	_mode_node.add_input("loco")
	_mode_node.set_input_reset(0, false)
	for i in 2:
		var an := AnimationNodeAnimation.new()
		_act_nodes.append(an)
		bt.add_node(StringName("act%d" % i), an, Vector2(0, 150 + i * 150))
		bt.add_node(StringName("act%d_speed" % i), AnimationNodeTimeScale.new(), Vector2(200, 150 + i * 150))
		bt.add_node(StringName("act%d_seek" % i), AnimationNodeTimeSeek.new(), Vector2(400, 150 + i * 150))
		bt.connect_node(StringName("act%d_speed" % i), 0, StringName("act%d" % i))
		bt.connect_node(StringName("act%d_seek" % i), 0, StringName("act%d_speed" % i))
		_mode_node.add_input("act%d" % i)
	bt.add_node(&"mode", _mode_node, Vector2(600, 0))
	bt.connect_node(&"mode", 0, &"upper_blend")
	bt.connect_node(&"mode", 1, &"act0_seek")
	bt.connect_node(&"mode", 2, &"act1_seek")
	bt.connect_node(&"output", 0, &"mode")
	tree = AnimationTree.new()
	tree.name = "AnimTree"
	# pose updates on the physics tick, before the actors' hit checks (deterministic hits)
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	tree.process_physics_priority = -10
	# every clip animates the same 24 bones, so the reset-to-rest pass is wasted work
	tree.deterministic = false
	tree.tree_root = bt
	anim_player.get_parent().add_child(tree)
	tree.root_node = tree.get_path_to(anim_player.get_node(anim_player.root_node))
	tree.anim_player = tree.get_path_to(anim_player)
	anim_player.stop()
	anim_player.active = false
	tree.active = true
	# the transition has no state until it is asked for one (without this the
	# character holds its rest pose until its first action)
	tree.set("parameters/mode/transition_request", "loco")
	_in_loco = true
	locomote(0.0, 1.0, 0.0)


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
		if AssetConfig.get_value(section, "shield", false):
			_shield_holder = holder
			shield_prop = prop
			_shield_bone = skeleton.find_bone(bone)
			_shield_radius = float(AssetConfig.get_value(section, "shield_radius", 0.2))
			var sbox := _local_aabb(prop, holder)
			_shield_center_local = sbox.get_center()
			# the face is the shield's thinnest axis, pointing away from the body
			var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			var ext := [sbox.size.x, sbox.size.y, sbox.size.z]
			var thin := 0
			for k in 3:
				if ext[k] < ext[thin]:
					thin = k
			_shield_normal_local = axes[thin]
			var hxf := skeleton.global_transform * skeleton.get_bone_global_pose(_shield_bone) * holder.transform
			var chest_bone := skeleton.find_bone("Spine02")
			var chest := skeleton.global_transform * skeleton.get_bone_global_pose(maxi(chest_bone, 0)).origin
			if (hxf.basis * _shield_normal_local).dot(hxf * _shield_center_local - chest) < 0.0:
				_shield_normal_local = -_shield_normal_local
		if AssetConfig.get_value(section, "weapon", false):
			_measure_blade(prop, holder, float(AssetConfig.get_value(section, "blade_from", 0.22)))
			var sheath: Node3D = null
			var sb := String(AssetConfig.get_value(section, "sheath_bone", ""))
			if skeleton.find_bone(sb) >= 0:
				var satt := BoneAttachment3D.new()
				satt.name = "Sheath_" + section
				satt.bone_name = sb
				skeleton.add_child(satt)
				sheath = Node3D.new()
				satt.add_child(sheath)
				var sinv := 1.0 / maxf(satt.global_basis.get_scale().x, 0.000001)
				sheath.position = (AssetConfig.get_value(section, "sheath_offset_position", Vector3.ZERO) as Vector3) * sinv
				sheath.rotation_degrees = AssetConfig.get_value(section, "sheath_rotation_deg", Vector3.ZERO)
				sheath.scale = holder.scale
				var rest := skeleton.find_bone(String(AssetConfig.get_value(section, "sheath_rest_bone", "")))
				if rest >= 0:
					_stands[section] = [skeleton.find_bone(sb), AssetConfig.get_value(section, "sheath_offset_position", Vector3.ZERO), rest,
							AssetConfig.get_value(section, "sheath_rest_at", Vector3.ZERO)]
			_weapons[section] = [holder, prop, skeleton.find_bone(bone), blade_base_local, blade_tip_local, sheath, butt_local]
			prop.visible = false
	# the first weapon section (prop_sword) is in use until set_weapon picks another
	for section in _weapons:
		set_weapon(section)
		break


## Blade = the prop mesh's longest axis, from the grip side (origin) to the far end.
## `from` skips the hilt: the blade starts that fraction of the way to the tip.
func _measure_blade(prop: Node3D, holder: Node3D, from: float) -> void:
	var box := AABB()
	var first := true
	var inv := holder.global_transform.affine_inverse()
	for n in _all_children(prop):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var axis := box.get_longest_axis_index()
	var lo := box.position[axis]
	var hi := box.end[axis]
	var tip := Vector3.ZERO
	tip[axis] = hi if absf(hi) >= absf(lo) else lo  # the far end from the grip
	blade_tip_local = tip
	butt_local = Vector3.ZERO
	butt_local[axis] = lo if absf(hi) >= absf(lo) else hi
	blade_base_local = tip * from
	print("[Visual] %s weapon blade %s: %.2f m long (holder space axis %d)" % [config_section, holder.get_parent().name,
		(holder.global_basis * (blade_tip_local - blade_base_local)).length(), axis])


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
				cache[key] = Game.make_toon_material(tex, col, config_section == "hero")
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
