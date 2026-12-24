extends Node3D
## Minimal arena: one square floor slab sized from tuning (arena_half_extent)
## plus four invisible walls as a backup to the hard position clamp.
##
## In the combat arena, pressing B (with the T spawner closed) or launching with --boss
## toggles Boss 1 Arena Mode: expands the floor to 16x16 m and spawns The Bell Warden
## (2,700 HP preset, or --boss-hp=<n>) with the West Bell echo marker.

const WALL_THICKNESS := 1.0
const WALL_HEIGHT := 3.0
const BOSS_SCENE := preload("res://scenes/boss_bell_warden.tscn")
const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")
const SHIORI_SCENE := preload("res://scenes/shiori_companion.tscn")
const ShioriScript := preload("res://scripts/actors/shiori_companion.gd")

## The combat test arena (D81): where the F3 stats panel and the T spawner live.
@export var is_combat_arena := true

## Session override for arena half-extent (0 = use Game.tuning.arena_half_extent).
var half_extent_override := 0.0
var boss_mode := false
var shiori_enabled := false
var _boss: Monster
var _shiori: CharacterBody3D
var _saved_cultist: Monster
var _bell_marker: MeshInstance3D

@onready var floor_mesh: MeshInstance3D = $Floor
var _walls: Array[CollisionShape3D] = []


## Before anything's _ready, so the hero already knows where he is when he sets his HP.
func _enter_tree() -> void:
	if is_combat_arena:
		add_to_group("combat_arena")


func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group(&"camera_passes")  # nobody sees these walls: the camera goes through
	add_child(body)
	for i in 4:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		body.add_child(cs)
		_walls.append(cs)
	_apply_floor_texture()
	rebuild()
	Game.tuning_reloaded.connect(rebuild)
	if is_combat_arena:
		apply_launch_flags.call_deferred()


## --boss and --shiori. With both, Shiori starts at the boss arena's anchor, not behind the hero.
func apply_launch_flags() -> void:
	if Game.start_boss:
		set_boss_mode(true)
	if Game.start_shiori:
		set_shiori_enabled(true, boss_mode)


func _unhandled_input(event: InputEvent) -> void:
	if not is_combat_arena:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode != KEY_B and key.physical_keycode != KEY_N or Controls.is_taken(key.physical_keycode):
		return
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	if spawner and spawner.visible:
		return
	if key.physical_keycode == KEY_B:
		set_boss_mode(not boss_mode)
	else:
		set_shiori_enabled(not shiori_enabled)
	get_viewport().set_input_as_handled()


## Frame the boss floor in the camera (0 = back to the normal arena).
func _frame_camera(extent: float) -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig and rig.has_method("set_arena_view"):
		rig.set_arena_view(extent)


func half_extent() -> float:
	return half_extent_override if half_extent_override > 0.0 else Game.tuning.arena_half_extent


func rebuild() -> void:
	var h := half_extent()
	var box := floor_mesh.mesh as BoxMesh
	box.size = Vector3(h * 2.0, 0.4, h * 2.0)
	var mat := box.material as ShaderMaterial
	mat.set_shader_parameter("half_extent", h)
	var off := h + WALL_THICKNESS * 0.5
	var specs := [
		[Vector3(off, WALL_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, h * 2.0 + 2.0)],
		[Vector3(-off, WALL_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, h * 2.0 + 2.0)],
		[Vector3(0, WALL_HEIGHT * 0.5, off), Vector3(h * 2.0 + 2.0, WALL_HEIGHT, WALL_THICKNESS)],
		[Vector3(0, WALL_HEIGHT * 0.5, -off), Vector3(h * 2.0 + 2.0, WALL_HEIGHT, WALL_THICKNESS)],
	]
	for i in 4:
		_walls[i].position = specs[i][0]
		(_walls[i].shape as BoxShape3D).size = specs[i][1]


## Hard clamp helper used by all actors (knockback, lunges, dodges, dashes).
func clamp_to_floor(p: Vector3, radius: float) -> Vector3:
	var lim := half_extent() - radius
	return Vector3(clampf(p.x, -lim, lim), p.y, clampf(p.z, -lim, lim))


## Metres of floor left on each side of `p`: toward -x, +x, -z and +z.
func room_around(p: Vector3) -> PackedFloat32Array:
	var h := half_extent()
	return PackedFloat32Array([h + p.x, h - p.x, h + p.z, h - p.z])


## The arena is flat at height 0 (WorldGround answers this on a map).
func floor_y(_p: Vector3) -> float:
	return 0.0


## The Warden at his place, before his fight or for it.
func place_boss(hp_override := -1.0) -> Monster:
	var boss: Variant = BOSS_SCENE.instantiate()
	boss.arena_preset = is_combat_arena
	boss.hp_override = hp_override if hp_override > 0.0 else Game.boss_hp_override
	get_parent().add_child(boss)
	_boss = boss as Monster
	half_extent_override = float(boss.arena_half_extent())
	rebuild()
	var bspot: Vector3 = boss.boss_spawn_pos()
	boss.global_position = bspot
	boss.facing_yaw = Hero.yaw_of(CombatMath.flat(boss.hero_entry_pos() - bspot).normalized())
	boss.rotation.y = boss.facing_yaw
	boss.reset_physics_interpolation()
	return _boss


## The camera, his bar and Shiori turn to the fight.
func begin_boss_fight() -> void:
	boss_mode = true
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	if hero:
		hero.reset_weapon_awakening()
		Game.on_dungeon_entered(hero)
	_frame_camera(half_extent_override)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_target"):
		hud.set_target(_boss)
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig and rig.has_method("frame_fight"):
		rig.frame_fight(_boss)
	if is_instance_valid(_shiori):
		_shiori.on_boss_entered()
		if not _boss.died.is_connected(_shiori.on_boss_defeated):
			_boss.died.connect(_shiori.on_boss_defeated)


## Toggles Boss 1 (The Bell Warden) in the combat arena. Returns the BossBellWarden when active.
func set_boss_mode(enabled: bool, hp_override := -1.0) -> Monster:
	if enabled == boss_mode:
		return _boss if enabled and is_instance_valid(_boss) else null
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var hud := get_tree().get_first_node_in_group("hud")
	if enabled:
		var spawner := get_tree().get_first_node_in_group("monster_spawner")
		if spawner and not spawner.spawned.is_empty():
			spawner.clear_spawned()
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Monster and not (e is BossScript):
				_saved_cultist = e as Monster
				_saved_cultist.remove_from_group("enemy")
				_saved_cultist.visible = false
				_saved_cultist.process_mode = Node.PROCESS_MODE_DISABLED
				_saved_cultist.collision.set_deferred("disabled", true)
				break
		var boss: Variant = place_boss(hp_override)
		var bspot: Vector3 = boss.boss_spawn_pos()
		if hero:
			hero.global_position = boss.hero_entry_pos()
			hero.facing_yaw = Hero.yaw_of(CombatMath.flat(bspot - hero.global_position).normalized())
			hero.rotation.y = hero.facing_yaw
			hero.reset_physics_interpolation()
		if is_instance_valid(_shiori) and hero:
			_shiori.global_position = boss.shiori_entry_pos()
			_shiori.reset_physics_interpolation()
		_ensure_bell_marker(boss.west_bell_pos())
		Fx.spawn_puff(bspot)
		begin_boss_fight()
		if is_combat_arena:
			Game.note_posted.emit("Boss 1: The Bell Warden (%.0f HP arena preset)   ·   B exits boss mode" % boss.max_hp)
		return boss

	boss_mode = false
	if is_instance_valid(_boss):
		_boss.remove_from_group("enemy")
		_boss.remove_from_group("boss")
		_boss.queue_free()
	_boss = null
	if is_instance_valid(_bell_marker):
		_bell_marker.visible = false
	half_extent_override = 0.0
	rebuild()
	_frame_camera(0.0)
	if hero:
		hero.reset_weapon_awakening()
		hero.global_position = clamp_to_floor(hero.global_position, Hero.RADIUS)
		hero.reset_physics_interpolation()
	if is_instance_valid(_saved_cultist):
		_saved_cultist.add_to_group("enemy")
		_saved_cultist.visible = true
		_saved_cultist.process_mode = Node.PROCESS_MODE_INHERIT
		_saved_cultist.collision.set_deferred("disabled", false)
		_saved_cultist.respawn()
		if hud and hud.has_method("set_target"):
			hud.set_target(_saved_cultist)
	Game.note_posted.emit("Arena: Hooded Cultist restored")
	return null


## Toggles Shiori (AI follower healer) in the combat arena (N hotkey or --shiori CLI flag).
## Combinable with Boss 1 mode (--boss / B). She appears behind the hero, or with at_boss_anchor
## (the launch path) at the boss arena's start anchor.
func set_shiori_enabled(enabled: bool, at_boss_anchor := false) -> CharacterBody3D:
	if enabled == shiori_enabled:
		return _shiori if enabled and is_instance_valid(_shiori) else null
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	if enabled:
		shiori_enabled = true
		var s: Variant = SHIORI_SCENE.instantiate()
		var spot := Vector3(0.0, 0.0, 2.8)
		if hero:
			var behind := -hero.forward()
			if behind.length_squared() < 0.01:
				behind = Vector3.BACK
			spot = clamp_to_floor(hero.global_position + behind.normalized() * 2.8, float(ShioriScript.RADIUS) + 0.1)
		if at_boss_anchor and boss_mode and is_instance_valid(_boss):
			spot = _boss.call("shiori_entry_pos")
		spot.y = 0.0
		s.position = spot
		get_parent().add_child(s)
		_shiori = s
		s.global_position = spot
		s.reset_physics_interpolation()
		Fx.ring(spot, 1.2, ShioriScript.JADE, 0.38)
		if boss_mode and is_instance_valid(_boss):
			s.on_boss_entered()
			if not _boss.died.is_connected(s.on_boss_defeated):
				_boss.died.connect(s.on_boss_defeated)
		elif is_combat_arena:  # in the story her lines come from the scene
			s.say(&"entry")
		if is_combat_arena:
			Game.note_posted.emit("Shiori joined (AI healer)   ·   N dismisses")
		return s

	shiori_enabled = false
	if is_instance_valid(_shiori):
		_shiori.remove_from_group("shiori")
		_shiori.queue_free()
	_shiori = null
	Game.note_posted.emit("Shiori dismissed")
	return null


func _ensure_bell_marker(pos: Vector3) -> void:
	if not is_instance_valid(_bell_marker):
		_bell_marker = MeshInstance3D.new()
		_bell_marker.name = "WestBellMarker"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.34
		cyl.bottom_radius = 0.42
		cyl.height = 0.14
		cyl.radial_segments = 16
		_bell_marker.mesh = cyl
		_bell_marker.material_override = Game.make_toon_material(null, Color(0.58, 0.44, 0.28))
		_bell_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bell_marker)
	_bell_marker.global_position = Vector3(pos.x, 0.07, pos.z)
	_bell_marker.visible = true


func _apply_floor_texture() -> void:
	var tex := AssetConfig.load_resource("environment", "floor_texture") as Texture2D
	if tex:
		var mat := (floor_mesh.mesh as BoxMesh).material as ShaderMaterial
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("floor_texture", tex)
		mat.set_shader_parameter("texture_tiles", float(AssetConfig.get_value("environment", "floor_texture_tiles", 1.0)))
