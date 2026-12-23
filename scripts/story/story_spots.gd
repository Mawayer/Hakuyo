class_name StorySpots
extends Node3D
## Every place on the map where F does something: what it says, when it is there, and how long F is held.
## The nearest one the hero can reach shows its prompt.

class Spot:
	var id := ""
	var at := Vector3.ZERO
	var say := ""
	var when := ""  ## a StoryLog condition
	var also := Callable()  ## one more, asked every time
	var hold := 0.0  ## seconds
	var reach := 1.9
	var act := Callable()
	var prop: Node3D  ## there only while the spot is
	var first := 0.0  ## metres it counts as nearer than it is, where two share a place

const HIT_LETS_GO := 0.5

var spots := {}  ## id -> Spot
var nearest: Spot
var held := 0.0
var hero: Hero
var folk: R1Npcs
var _holding: Spot
var _hp := 0.0
var _mark: Control
var _drawn := []


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_mark = Control.new()
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mark.draw.connect(_draw_mark)
	layer.add_child(_mark)


func add(id: String, at: Vector3, say: String, when: String, act: Callable, prop: Node3D = null, hold := 0.0, also := Callable()) -> Spot:
	var s := Spot.new()
	s.id = id
	s.at = at
	s.say = say
	s.when = when
	s.act = act
	s.hold = hold
	s.also = also
	s.prop = prop
	spots[id] = s
	if prop:
		add_child(prop)
		prop.position = at
		prop.visible = false
	return s


func is_there(s: Spot) -> bool:
	return Game.story.holds(s.when) and (not s.also.is_valid() or s.also.call())


func refresh() -> void:
	for s: Spot in spots.values():
		if s.prop:
			s.prop.visible = is_there(s)


## Does what F does here, at once: for the tests. False when it isn't there.
func use(id: String) -> bool:
	var s: Spot = spots.get(id)
	if s == null or not is_there(s):
		return false
	s.act.call()
	refresh()
	return true


func free_hands() -> bool:
	return not Game.is_modal_open() and not Game.hero_held and hero.state != Hero.State.DEAD and not get_tree().paused


func _physics_process(delta: float) -> void:
	nearest = null
	if hero == null:
		return
	var best := INF
	if free_hands():
		for s: Spot in spots.values():
			var to := s.at - hero.global_position
			var d := Vector2(to.x, to.z).length()
			if d < s.reach and absf(to.y) < 1.8 and d - s.first < best and is_there(s):
				best = d - s.first
				nearest = s
	if folk and folk.nearest and folk.nearest.distance < best and _holding == null:
		nearest = null  # the townsperson is closer, and has a prompt of his own
	if _holding:
		if nearest != _holding or not Input.is_action_pressed(&"interact") or hero.hp < _hp:
			_holding = null
			held = 0.0
		else:
			held += delta
			if held >= _holding.hold:
				var s := _holding
				_holding = null
				held = 0.0
				s.act.call()
				refresh()
	_place()


## F went down. True when it was for a spot.
func press() -> bool:
	if nearest == null:
		return false
	if nearest.hold > 0.0:
		_holding = nearest
		_hp = hero.hp
		held = 0.0
	else:
		nearest.act.call()
		refresh()
	return true


func _place() -> void:
	var cam := get_viewport().get_camera_3d()
	_mark.visible = nearest != null and cam != null and not cam.is_position_behind(nearest.at)
	if not _mark.visible:
		return
	var at := cam.unproject_position(nearest.at + Vector3.UP * 1.5)
	_mark.position = at.clamp(Vector2(160, 90), Vector2(1760, 900)).round()
	var now := [nearest.say, roundi(held * 40.0)]
	if now != _drawn:
		_drawn = now
		_mark.queue_redraw()


func _draw_mark() -> void:
	if nearest == null:
		return
	var w := 62.0 + HudKit.width(nearest.say, 20, true) + 22.0
	var box := Rect2(-w * 0.5, -23.0, w, 46.0)
	HudKit.frame(_mark, &"strap", box, 13.0)
	if held > 0.0 and nearest.hold > 0.0:
		_mark.draw_rect(Rect2(box.position + Vector2(5, 37), Vector2((w - 10.0) * minf(held / nearest.hold, 1.0), 4)), HudKit.GOLD)
	HudKit.keycap(_mark, Vector2(box.position.x + 32.0, 0), Controls.key_label(&"interact"), HudKit.PAPER, 18)
	HudKit.text(_mark, nearest.say, Vector2(box.position.x + 58.0, 0), 20, HudKit.PAPER, 0, true, 5)
