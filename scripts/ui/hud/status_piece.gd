class_name StatusPiece
extends HudPiece
## What is on the hero, under his panel: a burn, Quickening while it runs, and a meal's bonus.

var burn := BurnBadge.new()
var quick := QuickPill.new()
var meal := MealPill.new()


func _init() -> void:
	super(&"status", Vector2(48, 180))
	burn.size = Vector2(142, 28)
	quick.size = Vector2(240, 58)
	meal.size = Vector2(240, 58)
	for it: Control in [burn, quick, meal]:
		it.visible = false
		add_child(it)


func tick(now: Now) -> void:
	var hero := now.hero
	quick.visible = hero.quickening_active() and not now.stats_open
	quick.set_state(hero.quickening_left, hero.quickening_frac())
	meal.visible = hero.meal != &"" and not now.stats_open
	meal.set_state(hero.meal, hero.meal_left)
	show_burn(hero)


func show_burn(hero: Hero) -> void:
	var burning := hero != null and is_instance_valid(hero) and hero.has_burn()
	burn.set_burn(hero.burn_time if burning else 0.0)


## Stacks them from `y` down and says where the stack ends. The burn stands beside whatever comes first, or in its
## place; clear of the F3 column.
func lay(y: float, more_below: bool, stats_open: bool) -> float:
	burn.position = Vector2(300.0 if more_below or quick.visible or meal.visible else (392.0 if stats_open else 48.0), y)
	for it: Control in [quick, meal]:
		it.position = Vector2(48, y)
		if it.visible:
			y += it.size.y + 8.0
	return y


## Quickening while it runs: icon, seconds and a bar, in the blue of the hero's glow.
class QuickPill extends Control:
	const ENDING := 5.0  ## seconds left when the number turns gold
	var line := ""
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_state(left: float, frac: float) -> void:
		line = "%ds" % ceili(left)
		var state := [line, roundi(frac * 150.0)]
		if state != _drawn and visible:
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 14.0)
		HudKit.icon(self, &"quickening", Rect2(7, 7, 44, 44))
		draw_rect(Rect2(7, 7, 44, 44), Hero.QUICK_BLUE, false, 2.0)
		var words := HudKit.Words.new()
		words.add("Quickening", Vector2(61, 21), 19, HudKit.QUICK, 0, true)
		var ending: bool = int(line) <= ENDING
		words.add(line, Vector2(size.x - 14, 21), 19, HudKit.GOLD if ending else HudKit.PAPER, 2, true)
		HudKit.bar(self, Rect2(62, 39, 162, 7), _drawn[1] / 150.0 if not _drawn.is_empty() else 1.0, Hero.QUICK_BLUE)
		words.draw(self)


## A meal's bonus and the time it still has.
class MealPill extends Control:
	var line := ""
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_state(id: StringName, left: float) -> void:
		if id == &"":
			return
		line = "%d:%02d" % [ceili(left) / 60, ceili(left) % 60]
		var state := [id, line, left / float(ItemDB.row(id).buff.seconds)]
		if _drawn.is_empty() or state.slice(0, 2) != _drawn.slice(0, 2):
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		if _drawn.is_empty():
			return
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 14.0)
		InventoryPage.draw_item(self, _drawn[0], Rect2(4, 4, 50, 50))
		var words := HudKit.Words.new()
		words.add("Max HP +%d" % int(ItemDB.row(_drawn[0]).buff.hp), Vector2(61, 21), 19, HudKit.PAPER, 0, true)
		words.add(line, Vector2(size.x - 14, 21), 19, HudKit.PAPER, 2, true)
		HudKit.bar(self, Rect2(62, 39, 162, 7), _drawn[2], HudKit.HEAL)
		words.draw(self)


## status_burn: the seconds left; gone when it is cleansed or runs out.
class BurnBadge extends Control:
	var remaining := 0.0
	var badge_text := ""
	var _shown_tenths := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_burn(secs: float) -> void:
		remaining = maxf(secs, 0.0)
		var tenths := ceili(remaining * 10.0)
		visible = tenths > 0
		if tenths == _shown_tenths:
			return
		_shown_tenths = tenths
		badge_text = "%.1fs" % (tenths * 0.1) if tenths > 0 else ""
		queue_redraw()

	func _draw() -> void:
		HudKit.tag(self, size * 0.5, size.x, "", HudKit.ROSE)
		draw_colored_polygon(PackedVector2Array([Vector2(16, 4), Vector2(23, 14), Vector2(21, 22), Vector2(16, 24),
				Vector2(11, 22), Vector2(9, 14)]), Color("ff4426"))
		draw_colored_polygon(PackedVector2Array([Vector2(16, 12), Vector2(19, 18), Vector2(16, 22), Vector2(13, 18)]), HudKit.ROSE)
		var words := HudKit.Words.new()
		words.add("Burn", Vector2(32, 14), 18, HudKit.ROSE, 0, true)
		words.add(badge_text, Vector2(size.x - 10, 14), 18, HudKit.PAPER, 2, true)
		words.draw(self)
