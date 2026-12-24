class_name QuestTracker
extends CanvasLayer
## The quest he follows, small at the right edge: its step, how far it is, and which way. Hidden while a
## window, a talk or a scene is up. The arrow and the metres are for the step's place on the map.

const RIGHT := 1884.0
const TOP := 312.0  ## under the minimap
const WIDE := 380.0

var hero: Hero  ## and the rig: for the arrow. Without them (in the cave) there is none
var rig: Node3D
var _page: HudPiece
var _drawn := []
var _t := 0.0


func _ready() -> void:
	layer = 7
	_page = HudPiece.new(&"quests", Vector2(RIGHT, TOP))
	_page.bounds = func() -> Rect2: return Rect2(RIGHT - WIDE, TOP - 16.0, WIDE, 140.0) if visible else Rect2()
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_page.draw.connect(_draw_page)
	add_child(_page)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.1
	var key := Game.story.tracked
	visible = Game.story.is_active(key) and not Game.is_modal_open() and not Game.hero_held
	if not visible:
		return
	var far := -1
	var turn := 0.0
	var step := Game.story.step(key)
	if hero and rig and step.has("at"):
		var to := CombatMath.flat(Vector3(step.at[0], step.at[1], step.at[2]) - hero.global_position)
		far = roundi(to.length())
		turn = snappedf(atan2(to.dot(rig.ground_right()), to.dot(rig.ground_up())), 0.06)
	var now := [key, step.id, far, turn, Game.story.parts(key).map(func(g: Dictionary) -> int: return g.have)]
	if now != _drawn:
		_drawn = now
		_page.queue_redraw()


func _draw_page() -> void:
	var key := Game.story.tracked
	if not Game.story.is_active(key):
		return
	var words := HudKit.Words.new()
	var step := Game.story.step(key)
	var y := TOP
	words.add(QuestWindow.title(key), Vector2(RIGHT, y), 21, HudKit.GOLD, 2, true, 6, WIDE)
	y += 32.0
	for line in HudKit.wrap(step.label, 19, WIDE, true):
		words.add(line, Vector2(RIGHT, y), 19, HudKit.PAPER, 2, true, 6)
		y += 27.0
	for g in Game.story.parts(key):
		if g.label != "":
			words.add("%s  %s" % [g.label, "done" if g.have >= g.want else "%d / %d" % [g.have, g.want]], Vector2(RIGHT, y), 18, HudKit.JADE if g.have >= g.want else HudKit.MUTED, 2, true, 6)
			y += 25.0
	if _drawn.size() > 2 and int(_drawn[2]) > 4:
		words.add("%d m" % int(_drawn[2]), Vector2(RIGHT - 34, y + 6), 18, HudKit.PAPER, 2, true, 6)
		_page.draw_set_transform(Vector2(RIGHT - 13, y + 6), _drawn[3])
		_page.draw_colored_polygon(PackedVector2Array([Vector2(0, -14), Vector2(11, 11), Vector2(0, 5), Vector2(-11, 11)]), HudKit.DARK)
		_page.draw_colored_polygon(PackedVector2Array([Vector2(0, -10), Vector2(7, 7), Vector2(0, 3), Vector2(-7, 7)]), HudKit.GOLD)
		_page.draw_set_transform(Vector2.ZERO)
	y += 24.0 if _drawn.size() > 2 and int(_drawn[2]) > 4 else 0.0
	_page.draw_polygon(PackedVector2Array([Vector2(RIGHT - WIDE - 40, TOP - 22), Vector2(RIGHT + 18, TOP - 22), Vector2(RIGHT + 18, y - 4), Vector2(RIGHT - WIDE - 40, y - 4)]),
			PackedColorArray([Color(HudKit.DARK, 0.0), Color(HudKit.DARK, 0.6), Color(HudKit.DARK, 0.6), Color(HudKit.DARK, 0.0)]))
	words.draw(_page)
