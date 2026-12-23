class_name InventoryPreview
extends TextureRect
## The hero himself on the window's evening deck, in what he wears now. A second model in a little world
## of its own, built while the game loads and drawn only while the window is open. Dragging turns him.

const AT := InventoryPage.STAGE_RECT

var visual: CharacterVisual
var _view: SubViewport
var _yaw := 0.0
var _set: Node3D  ## camera and hero, turned so the world's sun falls on his face
var _role := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	position = AT.position
	size = AT.size


func show_hero(hero: Hero) -> void:
	if _view == null:
		_build()
	# as sharp as the window it is on
	var k := clampf(get_window().size.y / 1080.0, 1.0, 2.0)
	_view.size = Vector2i(AT.size * k)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visual.process_mode = Node.PROCESS_MODE_INHERIT
	_yaw = 38.0
	_face_sun()
	turn(0.0)
	_role = -1
	dress(hero)


## Builds the model and draws it once out of sight, so the first opening doesn't stop a fight for it.
func warm(hero: Hero) -> void:
	if _view == null:
		show_hero(hero)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		visual.process_mode = Node.PROCESS_MODE_DISABLED


## The window is shut: nothing here runs or draws.
func rest() -> void:
	if _view:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		visual.process_mode = Node.PROCESS_MODE_DISABLED


func dress(hero: Hero) -> void:
	if visual == null:
		return
	visual.dress(Game.gear().worn_set(), Game.wardrobe().worn_set(), Game.wardrobe().show_helmet)
	if hero.role == _role:
		return
	_role = hero.role
	var armed := hero.role != Hero.Role.FISTS
	var twin := hero.role == Hero.Role.SWORDSMAN
	if armed:
		visual.set_weapon(Game.weapon_prop())
	visual.fit_twins(twin)
	visual.set_weapon_shown(armed)
	visual.set_shield_shown(hero.role == Hero.Role.LANCER)
	visual.set_weapon_drawn(armed)
	visual.set_combat_idle_clip("twin_ready" if twin else ("knight_ready" if armed else Game.tuning.hero_unarmed_idle_clip))
	visual.set_combat_idle(armed, true)
	visual.locomote(0.0, 1.0, 0.0)


## The toon shader takes its light from the world's sun, so the little stage turns toward that.
func _face_sun() -> void:
	var sun := get_tree().get_first_node_in_group("sun") as Node3D
	if sun:
		var to_sun := sun.global_basis.z
		_set.rotation.y = atan2(to_sun.x, to_sun.z) + deg_to_rad(32.0)


func turn(pixels: float) -> void:
	_yaw = wrapf(_yaw + pixels * 0.6, -180.0, 180.0)
	if visual:
		visual.rotation_degrees.y = 180.0 + _yaw


func _build() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d9a7a0")
	env.environment.ambient_light_energy = 0.7
	_view.add_child(env)
	_set = Node3D.new()
	_view.add_child(_set)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -32, 0)
	sun.light_color = Color("ffe6c4")
	_set.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.rotation_degrees.x = -7.0
	cam.position = Vector3(0, 0.56, 0) + cam.basis.z * 3.9
	_set.add_child(cam)
	visual = CharacterVisual.new()
	_set.add_child(visual)
	texture = _view.get_texture()
