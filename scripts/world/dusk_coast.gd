class_name DuskCoast
extends Node3D
## Region 1, the Dusk Coast: the island, its people and camps, and the hero walking on it.

const WAKE := Vector3(43.6, 0.9, -26.0)

@onready var ground: WorldGround = $Ground
@onready var coast: Node3D = $Coast
@onready var hero: Hero = $Hero
@onready var folk: R1Npcs = $Folk
@onready var camps: Camps = $Camps
@onready var rig: Node3D = $CameraRig
var story: StoryWorld
var _steps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://region1/steps.json"))
var _lifted := false
const VIEWS: Array[Vector3] = [Vector3(43.6, 0.9, -26), Vector3(91, 1.5, -31), Vector3(66, 4.5, -108), Vector3(92, 12.5, -144), Vector3(163, 12.5, -158),
		Vector3(193, 12.5, -156), Vector3(216, 12.5, -178), Vector3(255, 8.5, -138), Vector3(250, 1.53, -92)]


func _enter_tree() -> void:
	add_to_group("story_world")


func _ready() -> void:
	coast.walker = hero
	coast.fit_actor(hero)
	story = StoryWorld.new()
	add_child(story)


	_build_filter()
	if not Game.automated:
		_prime()


func _process(_dt: float) -> void:
	folk.display(hero.global_position)
	_align_feet()


## Low draws the world smaller and without smoothing: this softens its edges again.
func _build_filter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var soften := ColorRect.new()
	soften.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soften.material = ShaderMaterial.new()
	(soften.material as ShaderMaterial).shader = preload("res://region1/resolve.gdshader")
	soften.visible = Game.quality == Game.Quality.LOW
	layer.add_child(soften)
	soften.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.quality_changed.connect(func(q: int) -> void: soften.visible = q == Game.Quality.LOW)


## Behind a card, the camps' monsters are made and everything the island shows is drawn once in both cameras,
## the fights included, so nothing stutters in later.
func _prime() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var cover := ColorRect.new()
	cover.color = Color("112934")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.draw.connect(func() -> void: HudKit.text(cover, "The Dusk Coast", Vector2(960, 540), 44, HudKit.PAPER, 1, true))
	layer.add_child(cover)
	add_child(layer)
	get_tree().paused = true
	var mode: int = rig.mode
	var cam := get_viewport().get_camera_3d()
	# first: the graphics driver goes on working on them for a while. Past the near edge, which the isometric
	# view has far from the camera: what lies before it isn't drawn at all
	await hero.warm_effects(cam.global_position - cam.global_basis.z * (cam.near + 5.0))
	await camps.build_all()
	await folk.warm()
	var here := hero.global_position
	for m: int in [0, 1]:
		rig.set_mode(m, false)
		for at: Vector3 in VIEWS:
			hero.global_position = at
			hero.reset_physics_interpolation()
			coast.walker = hero
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
		await camps.show_kinds(get_viewport().get_camera_3d())
	hero.global_position = here
	hero.reset_physics_interpolation()
	rig.set_mode(mode, false)
	await RenderingServer.frame_post_draw
	get_tree().paused = false
	layer.queue_free()


## His feet on the steps of the two stairs, whose collision is a ramp.
func _align_feet() -> void:
	var p := hero.global_position
	var up := 0.0
	if absf(p.x - 92.0) < 3.0 or (p.x > 235.0 and p.x < 253.0):
		for s: Array in _steps:
			var d := Vector2(absf(p.x - s[1]), absf(p.z - s[3]))
			if s[4] == 90:
				d = Vector2(d.y, d.x)
			if d.x < 2.82 and d.y <= 0.25 * s[5][2]:
				up = maxf(up, s[2] + 0.003 - p.y)
	up = clampf(up, 0.0, 0.25)
	if up > 0.0 or _lifted:
		hero.visual.position.y = up
	_lifted = up > 0.0
