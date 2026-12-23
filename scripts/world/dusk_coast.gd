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


func _enter_tree() -> void:
	add_to_group("story_world")


func _ready() -> void:
	coast.walker = hero
	coast.fit_actor(hero)
	story = StoryWorld.new()
	add_child(story)


func _process(_dt: float) -> void:
	folk.display(hero.global_position)
