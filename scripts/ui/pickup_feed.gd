class_name PickupFeed
extends Control
## What the hero just picked up, at the lower right: the newest at the bottom, the same thing again adds
## to its line, and each line fades on its own. A full bag says what stayed behind.

const WIDE := 330.0
const TALL := 54.0
const STEP := 60.0
const MOST := 5
const STAY := 3.6
const FADE := 0.5
const BOTTOM := Vector2(1868, 892)  ## the lower right corner of the newest line

var lines: Array[Dictionary] = []  ## {id, n, lost, t}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(WIDE, STEP * MOST)
	position = BOTTOM - size


func add(id: StringName, n: int, lost := false) -> void:
	for l in lines:
		if l.id == id and l.lost == lost:
			l.n += n
			l.t = STAY
			queue_redraw()
			return
	lines.append({"id": id, "n": n, "lost": lost, "t": STAY})
	if lines.size() > MOST:
		lines.pop_front()
	queue_redraw()


func tick(dt: float) -> void:
	if lines.is_empty():
		return
	for l in lines:
		var was: float = l.t
		l.t -= dt
		if l.t < FADE or was > STAY - 0.2:  # sliding in or fading out
			queue_redraw()
	lines = lines.filter(func(l: Dictionary) -> bool: return l.t > 0.0)


func _draw() -> void:
	var words := HudKit.Words.new()
	for i in lines.size():
		var l := lines[i]
		var a := clampf(l.t / FADE, 0.0, 1.0)
		var slide := pow(clampf((l.t - STAY + 0.2) / 0.2, 0.0, 1.0), 2.0) * 40.0
		var r := Rect2(slide, size.y - STEP * (lines.size() - i) + STEP - TALL, WIDE, TALL)
		var gear := ItemDB.type(l.id) == "gear"
		var edge: Color = HudKit.ROSE if l.lost else (ItemDB.rarity_color(l.id) if gear else HudKit.STITCH)
		# dark on the right, open to the field on the left
		draw_polygon([r.position, Vector2(r.position.x + 90.0, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x + 90.0, r.end.y), Vector2(r.position.x, r.end.y)],
				[Color(HudKit.DARK, 0.0), Color(HudKit.DARK, 0.8 * a), Color(HudKit.DARK, 0.9 * a), Color(HudKit.DARK, 0.9 * a), Color(HudKit.DARK, 0.8 * a), Color(HudKit.DARK, 0.0)])
		draw_rect(Rect2(r.end.x - 4.0, r.position.y, 4.0, TALL), Color(edge, a))
		InventoryPage.draw_item(self, l.id, Rect2(r.end.x - 62.0, r.position.y, TALL, TALL), Color(1, 1, 1, a * (0.6 if l.lost else 1.0)))
		var line := ItemDB.title(l.id) + ("  ×%d" % l.n if l.n > 1 else "")
		var right := r.end.x - 72.0
		var ink := Color(ItemDB.rarity_color(l.id) if gear else HudKit.PAPER, a)
		if l.lost:
			words.add(line, Vector2(right, r.position.y + 17.0), 18, ink, 2, true, 6, WIDE - 84.0)
			words.add("Bag full: left behind", Vector2(right, r.position.y + 38.0), 16, Color(HudKit.ROSE, a), 2, true, 5)
		else:
			words.add(line, Vector2(right, r.get_center().y), 20, ink, 2, true, 6, WIDE - 84.0)
	words.draw(self)
