class_name IslandMap
extends RefCounted
## The painted map of the Dusk Coast, north up, and what is marked on it: for the minimap and the map on M (D219).
## tools/map/map_paint.py paints both pictures.

const ART := preload("res://assets/ui/map/dusk_coast.png")
const SHEET := preload("res://assets/ui/map/marks.png")
const MIDDLE := Vector2(150.0, -110.0)  ## x and z at the picture's middle
const METRES := Vector2(408.86, 230.0)  ## what the picture shows
const CELL := 128.0
## The sheet's marks, four to a row, right of the compass frame. PLAIN is white, for plates in the same draw.
enum Mark { HERO, FOE, LIT, DARK, NEW, READY, GOAL, OTHER_GOAL, RING, POINTER, RIPPLE, PLAIN }
const SAME_PLACE := 3.0  ## m: two errands closer than this share a mark
## Which mark wins where several share a place, the strongest first.
const RANK := [Mark.READY, Mark.GOAL, Mark.NEW, Mark.OTHER_GOAL]

## The island's parts: the first that holds the point names it. [name, x and z of the near corner, size]
const PLACES := [
	["The Sea-Gate", Rect2(205, -102, 110, 90)],
	["Haru's Landing", Rect2(74, -58, 90, 70)],
	["Shipwreck Beach", Rect2(-60, -46, 134, 70)],
	["South-West Meadow", Rect2(-60, -117, 200, 75)],
	["Pine Shore Shrine", Rect2(72, -160, 42, 43)],
	["Shrine Forest", Rect2(-60, -240, 210, 123)],
	["Standing Stones", Rect2(150, -240, 71, 160)],
	["Volcanic Terraces", Rect2(221, -240, 120, 138)],
]


## Where a place lies on the picture, 0 to 1 each way.
static func at(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - MIDDLE) / METRES + Vector2(0.5, 0.5)


static func place(p: Vector3) -> String:
	for row: Array in PLACES:
		if (row[1] as Rect2).has_point(Vector2(p.x, p.z)):
			return row[0]
	return "The Dusk Coast"


## The angle that turns the sheet's arrow, which points up, along a direction on the ground.
static func bearing(way: Vector3) -> float:
	return atan2(way.x, -way.z)


static func draw(on: CanvasItem, mark: Mark, centre: Vector2, size: float, turn := 0.0, tint := Color.WHITE) -> void:
	on.draw_set_transform(centre, turn)
	on.draw_texture_rect_region(SHEET, Rect2(Vector2.ONE * size * -0.5, Vector2.ONE * size),
			Rect2(512.0 + mark % 4 * CELL, mark / 4 * CELL, CELL, CELL), tint)
	on.draw_set_transform(Vector2.ZERO)


## A filled plate from the same sheet, so it costs no draw of its own.
static func plate(on: CanvasItem, r: Rect2, color: Color) -> void:
	on.draw_texture_rect_region(SHEET, r, Rect2(512.0 + Mark.PLAIN % 4 * CELL + 32.0, Mark.PLAIN / 4 * CELL + 32.0, 64, 64), color)


## The three lanterns: [{"id", "at", "mark", "title"}]
static func lanterns() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in StoryWorld.LANTERNS:
		var l: Dictionary = StoryWorld.LANTERNS[id]
		out.append({"id": id, "at": l.at, "mark": Mark.LIT if Game.story.flags.has("lit_" + id) else Mark.DARK, "title": l.title})
	return out


## What the quests ask for, and where: [{"at", "mark", "tracked", "rows": [[key, quest's title, what to do]]}]
## `where` tells where someone stands (a Callable: id -> Vector3, INF for nobody).
static func errands(where: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var story := Game.story
	for key: String in StoryLog.table():
		if story.is_active(key):
			var step := story.step(key)
			if step.has("at"):
				var mark := Mark.READY if story.is_ready(key) else (Mark.GOAL if story.tracked == key else Mark.OTHER_GOAL)
				_add(out, Vector3(step.at[0], step.at[1], step.at[2]), mark, story.tracked == key, [key, QuestWindow.title(key), step.label])
		elif story.can_start(key):
			var p: Vector3 = where.call(StoryLog.quest(key).giver)
			if p.is_finite():
				_add(out, p, Mark.NEW, false, [key, QuestWindow.title(key), "Someone here has a request"])
	return out


static func _add(out: Array[Dictionary], p: Vector3, mark: Mark, tracked: bool, row: Array) -> void:
	for e in out:
		if CombatMath.flat(e.at - p).length() < SAME_PLACE:
			e.rows.append(row)
			e.tracked = e.tracked or tracked
			if RANK.find(mark) < RANK.find(e.mark):
				e.mark = mark
			return
	out.append({"at": p, "mark": mark, "tracked": tracked, "rows": [row]})
