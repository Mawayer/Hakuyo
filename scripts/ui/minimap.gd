class_name MiniMap
extends Control
## The round map at the top right, north up (Astra pack 38's compass, D164, D219): the island around the hero, foes,
## lanterns and what the quests ask for. The followed quest stays on the rim while it is out of reach.
## Three draws: the island, the frame with all its marks from one sheet, and the place's name.

const FRAME := Rect2(1658, 31, 222, 222)
const NAME := Rect2(1667, 243, 204, 28)
const GLASS := 87.0  ## px from the middle to the frame's inner edge
const REACH := 38.0  ## m from the hero to that edge: a pack wakes at 36
const RIM := 74.0    ## px: where a far goal waits
const LOOK_EVERY := 0.25

var world: DuskCoast  ## the island; without one there is no minimap
var foes := 0  ## drawn now; the tests read it
var goal_at := Vector2.INF  ## the followed quest's mark, from the middle; the tests read it
var _land: ColorRect
var _over: Control
var _name: Control
var _place := ""
var _errands: Array[Dictionary] = []
var _lanterns: Array[Dictionary] = []
var _look := 0.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_land = ColorRect.new()
	_land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_land.position = FRAME.get_center() - Vector2.ONE * GLASS
	_land.size = Vector2.ONE * GLASS * 2.0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/minimap.gdshader")
	paint.set_shader_parameter(&"island", IslandMap.ART)
	paint.set_shader_parameter(&"span", Vector2.ONE * REACH * 2.0 / IslandMap.METRES)
	_land.material = paint
	add_child(_land)
	_over = _layer(_draw_over)
	_name = _layer(_draw_name)


func _layer(paint: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint)
	add_child(c)
	return c


## The screen it takes, its name's plate included.
static func rect() -> Rect2:
	return FRAME.merge(NAME)


func tick(dt: float) -> void:
	visible = is_instance_valid(world) and not Game.hero_held and not Game.is_modal_open()
	if not visible:
		return
	_t += dt
	_look -= dt
	var here := world.hero.get_global_transform_interpolated().origin
	if _look <= 0.0:
		_look = LOOK_EVERY
		_errands = IslandMap.errands(world.story.stands)
		_lanterns = IslandMap.lanterns()
		var now := IslandMap.place(here)
		if now != _place:
			_place = now
			_name.queue_redraw()
	(_land.material as ShaderMaterial).set_shader_parameter(&"at", IslandMap.at(here))
	_over.queue_redraw()


func _draw_over() -> void:
	if not is_instance_valid(world):
		return
	var mid := FRAME.get_center()
	var hero := world.hero
	var here := hero.get_global_transform_interpolated().origin
	for l in _lanterns:
		var p := _to(l.at, here)
		if p.length() < RIM:
			IslandMap.draw(_over, l.mark, mid + p, 26.0)
	goal_at = Vector2.INF
	for e in _errands:
		var p := _to(e.at, here)
		var far := p.length() > RIM
		if far and not e.tracked:
			continue
		p = p.limit_length(RIM)
		if e.tracked:
			goal_at = p
			var beat := fposmod(_t, 1.6) / 1.6
			IslandMap.draw(_over, IslandMap.Mark.RING, mid + p, 16.0 + 24.0 * beat, 0.0, Color(1, 1, 1, 1.0 - beat))
		if far:
			IslandMap.draw(_over, IslandMap.Mark.POINTER, mid + p, 22.0, p.angle() + PI * 0.5)
		else:
			IslandMap.draw(_over, e.mark, mid + p, 24.0)
	foes = 0
	var ringers := world.story.side.ringers()
	for m in ringers:  # they only carry a bell: a ripple, for those who play without sound
		var p := _to(m.get_global_transform_interpolated().origin, here)
		if p.length() < RIM:
			var beat := fposmod(_t, 1.1) / 1.1
			IslandMap.draw(_over, IslandMap.Mark.RIPPLE, mid + p, 14.0 + 16.0 * beat, 0.0, Color(1, 1, 1, 1.0 - 0.7 * beat))
	for node in get_tree().get_nodes_in_group("enemy"):
		var m := node as Monster
		if m == null or m.state == Monster.State.DEAD or not m.visible or m in ringers:
			continue
		var p := _to(m.get_global_transform_interpolated().origin, here)
		if p.length() < GLASS - 6.0:
			foes += 1
			IslandMap.draw(_over, IslandMap.Mark.FOE, mid + p, 17.0)
	IslandMap.draw(_over, IslandMap.Mark.HERO, mid, 30.0, IslandMap.bearing(hero.forward()))
	_over.draw_texture_rect_region(IslandMap.SHEET, FRAME, Rect2(0, 0, 512, 512))
	IslandMap.plate(_over, NAME.grow(0.75), HudKit.STITCH)
	IslandMap.plate(_over, NAME.grow(-0.75), HudKit.DARK)


func _draw_name() -> void:
	HudKit.text(_name, _place, NAME.get_center(), 18, HudKit.PAPER, 1, true, 0, NAME.size.x - 8.0)


static func _to(p: Vector3, here: Vector3) -> Vector2:
	return Vector2(p.x - here.x, p.z - here.z) * (GLASS / REACH)
