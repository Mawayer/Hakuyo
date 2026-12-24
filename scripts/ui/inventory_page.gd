class_name InventoryPage
extends Control
## What the inventory shows, drawn like the rest of the HUD: slots, then icons, then plates, then text.
## It redraws only when something on it changes. `spots` is everything the mouse can touch.

const ATLAS := preload("res://assets/ui/items41/atlas.png")
const WOOD := preload("res://assets/ui/inventory/wood.png")
const BANNER := preload("res://assets/ui/inventory/banner.png")
const STAGE := preload("res://assets/ui/inventory/stage.png")
const FLAP := preload("res://assets/ui/inventory/flap.png")

const FRAME := Rect2(190, 104, 1540, 916)
const STAGE_RECT := Rect2(362, 196, 380, 532)
const GEAR_LEFT := 246.0
const GEAR_RIGHT := 762.0
const GEAR := 96.0
const GEAR_STEP := 177.0
const LOOK := 80.0
const LOOK_Y := 782.0
const RIGHT := 916.0  ## the bag's side
const GRID := Vector2(RIGHT, 246.0)
const CELL := 112.0
const STEP := Vector2(126.0, 121.0)
const COLUMNS := 6
const CARD := Vector2(364, 138)
const TOTALS_Y := 944.0
const FOOT_Y := 880.0
const TABS: Array[String] = ["Bag", "Materials", "Quest items", "Looks"]
const LEFT_SLOTS: Array[StringName] = [&"helmet", &"armor", &"weapon"]
const RIGHT_SLOTS: Array[StringName] = [&"gloves", &"boots", &"shield"]
const ROLES := ["", "Wanderer", "Guardian", "Duelist"]
## Rarity frames on the atlas; the two rarest wear the amber one in their own colour.
const RARITY_FRAME := {"blank": Vector2(1228, 956), "verdant": Vector2(4, 1092), "amber": Vector2(140, 1092), "crimson": Vector2(140, 1092), "gilded": Vector2(140, 1092)}
const QUEST_MARK := Rect2(279, 1095, 35, 44)  ## the "!" alone, without the empty rest of its cell
const LOW_HP := 0.25
## A faint picture of what an empty slot takes.
const GHOST := {&"weapon": &"item_t1_weapon_sword", &"shield": &"item_t1_shield_buckler", &"helmet": &"arm_t1_guardian_helmet", &"armor": &"arm_t1_guardian_armor",
		&"gloves": &"arm_t1_guardian_gloves", &"boots": &"arm_t1_guardian_boots", &"hat": &"cos_woven_rain_kasa", &"outfit": &"cos_dusk_outfit",
		&"cape": &"cos_dockworker_mantle", &"weapon_skin": &"cos_seam_weapon_skin"}

var window: InventoryWindow
var tab := InventoryWindow.Tab.BAG
var frame := FRAME
var hot := {}  ## the spot under the mouse
var spots: Array[Dictionary] = []
var message := ""
var totals := []  ## [caption, value] pairs, as shown
var _bad := false
var _message_t := 0.0
var _hurt := 0.0  ## a hit just landed: the frame's edge lights red
var _hp_was := -1.0
var _max_was := 0.0
var _at := Vector2.ZERO
var _hero: Hero
var _line := 1.0
var _drawn := []

static var _slot_box: StyleBoxTexture
static var _flap_box: StyleBoxTexture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## What never changes: the wood, the red cloth and the evening behind the hero.
class Backdrop extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		HudKit.frame(self, &"panel", FRAME, 46.0)
		var inner := FRAME.grow(-24.0)
		draw_texture_rect(WOOD, inner, true)
		draw_rect(inner, Color(HudKit.DARK, 0.18))
		# the light comes from the evening on the left
		var x := inner.position.x
		draw_polygon([inner.position, Vector2(x + 780, inner.position.y), Vector2(x + 780, inner.end.y), Vector2(x, inner.end.y)],
				[Color("e58a4a30"), Color("e58a4a00"), Color("e58a4a00"), Color("e58a4a18")])
		for y: float in [inner.position.y, inner.end.y - 14.0]:
			var top := y == inner.position.y
			draw_polygon([Vector2(x, y), Vector2(inner.end.x, y), Vector2(inner.end.x, y + 14), Vector2(x, y + 14)],
					[Color(0, 0, 0, 0.4 if top else 0.0), Color(0, 0, 0, 0.4 if top else 0.0), Color(0, 0, 0, 0.0 if top else 0.4), Color(0, 0, 0, 0.0 if top else 0.4)])
		draw_rect(inner, HudKit.STITCH, false, 2.0)
		# bronze nails, only where no word stands on them
		for nail: Vector2 in [Vector2(18, 18), Vector2(inner.size.x - 18, 18), Vector2(18, inner.size.y - 18), Vector2(inner.size.x - 18, inner.size.y - 18),
				Vector2(666, 18), Vector2(666, inner.size.y - 18)]:
			draw_circle(inner.position + nail, 6.0, HudKit.DARK)
			draw_circle(inner.position + nail - Vector2(0, 1), 4.0, Color("8a6242"))
			draw_circle(inner.position + nail - Vector2(1, 2), 1.5, Color("d8a878"))
		# the bag's tray and the seam between the halves
		var tray := Rect2(RIGHT - 18.0, GRID.y - 18.0, STEP.x * COLUMNS - (STEP.x - CELL) + 36.0, STEP.y * 5 - (STEP.y - CELL) + 34.0)
		draw_rect(tray, Color("140f18b8"))
		draw_rect(tray, HudKit.STITCH, false, 2.0)
		var seam := 880.0
		draw_rect(Rect2(seam - 1.0, inner.position.y + 56.0, 2.0, inner.size.y - 84.0), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(seam + 1.0, inner.position.y + 56.0, 1.5, inner.size.y - 84.0), Color(HudKit.STITCH, 0.8))
		# what is under the bag and under the hero stands on strips of its own, off the seams
		for strip: Rect2 in [Rect2(tray.position.x, 870, tray.size.x, 104), Rect2(GEAR_LEFT, LOOK_Y - 14.0, GEAR_RIGHT + GEAR - GEAR_LEFT, 126)]:
			draw_rect(strip, Color("140f18b8"))
			draw_rect(strip, HudKit.STITCH, false, 2.0)
		# the evening, with his shadow on the deck
		draw_texture_rect(STAGE, STAGE_RECT, false)
		draw_set_transform(Vector2(STAGE_RECT.get_center().x, STAGE_RECT.position.y + 438.0), 0.0, Vector2(1.0, 0.24))
		for i in 6:
			draw_circle(Vector2.ZERO, 86.0 - i * 10.0, Color(0.05, 0.02, 0.08, 0.13))
		draw_set_transform(Vector2.ZERO)
		draw_rect(STAGE_RECT.grow(2.0), HudKit.DARK, false, 5.0)
		draw_rect(STAGE_RECT.grow(5.0), HudKit.STITCH, false, 2.0)
		for corner: Vector2 in [STAGE_RECT.position, STAGE_RECT.end, Vector2(STAGE_RECT.position.x, STAGE_RECT.end.y), Vector2(STAGE_RECT.end.x, STAGE_RECT.position.y)]:
			HudKit.picture(self, HudKit.GEM, corner, 26.0)
		# the cloth, its tails kept their own width
		var at := Rect2(FRAME.get_center().x - 330.0, FRAME.position.y - 42.0, 660.0, 104.0)
		var k := at.size.y / 128.0
		var tail := 130.0 * k
		draw_texture_rect_region(BANNER, Rect2(at.position, Vector2(tail, at.size.y)), Rect2(0, 0, 130, 128))
		draw_texture_rect_region(BANNER, Rect2(at.position + Vector2(tail, 0), Vector2(at.size.x - tail * 2.0, at.size.y)), Rect2(130, 0, 508, 128))
		draw_texture_rect_region(BANNER, Rect2(at.end.x - tail, at.position.y, tail, at.size.y), Rect2(638, 0, 130, 128))
		HudKit.text(self, "Inventory", at.get_center() - Vector2(0, 3), 42, HudKit.PAPER, 1, true, 8)


# ---------------------------------------------------------------- state
func say(line: String, bad := false) -> void:
	message = line
	_bad = bad
	_message_t = 2.6 if line != "" else 0.0


func tick(delta: float) -> void:
	if _hero:
		if _hp_was >= 0.0 and _hero.hp < _hp_was - 0.01 and _hero.max_hp == _max_was:
			_hurt = 1.0
		_hp_was = _hero.hp
		_max_was = _hero.max_hp
	_hurt = maxf(_hurt - delta * 2.2, 0.0)
	if _message_t > 0.0:
		_message_t -= delta
		if _message_t <= 0.0:
			message = ""


func spot_at(at: Vector2) -> Dictionary:
	for i in range(spots.size() - 1, -1, -1):  # what lies on top was added last
		if (spots[i].rect as Rect2).has_point(at):
			return spots[i]
	return {}


## The first spot of a kind (and key), for the tests and the drag.
func spot(kind: String, key: Variant = null) -> Dictionary:
	for s in spots:
		if s.kind == kind and (key == null or s.get("key") == key):
			return s
	return {}


func hover(at: Vector2) -> void:
	hot = spot_at(at)
	_at = at


func refresh(hero: Hero) -> void:
	_hero = hero
	_layout()
	var crit := roundi(hero.crit_rate * 100.0)
	totals = [["HP", "%d / %d" % [ceili(hero.hp), roundi(hero.max_hp)]], ["MP", "%d / %d" % [floori(hero.reserve.mp), roundi(hero.max_mp)]], ["ATK", "%d%%" % roundi(hero.effective_attack_mult() * 100.0)],
			["DEF", "%d" % roundi(hero.effective_defense())], ["Crit", "%d%%  ×%s" % [crit, String.num(hero.crit_damage, 2)]],
			["Guard", "%d" % roundi(hero.guard_max) if hero.has_shield_equipped() else "–"]]
	var screen := Vector2(get_window().size) / Vector2(1920, 1080)
	_line = maxf(1.0, 1.0 / maxf(minf(screen.x, screen.y), 0.1))
	var state := [tab, hot.get("kind"), hot.get("key"), window.drag.get("kind"), window.drag.get("key"), window.asking.duplicate(), message, _line, hero.role,
			str(spots), str(totals), Game.progress().coins, Game.progress().level, Game.bag().potion_pin, Game.bag().used(), Game.wardrobe().show_helmet,
			ceili(hero.potion_cd), ceili(hero.meal_cd), ceili(_hurt * 12.0), _throwing()]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func _add(kind: String, key: Variant, rect: Rect2, more := {}) -> void:
	spots.append({"kind": kind, "key": key, "rect": rect}.merged(more))


func _layout() -> void:
	spots.clear()
	var b := Game.bag()
	var w := Game.wardrobe()
	_add("stage", null, STAGE_RECT)
	for side: Array in [[LEFT_SLOTS, GEAR_LEFT], [RIGHT_SLOTS, GEAR_RIGHT]]:
		for i in 3:
			var slot: StringName = side[0][i]
			var id := Game.gear().item_in(slot)
			_add("gear", slot, Rect2(side[1], STAGE_RECT.position.y + 6.0 + GEAR_STEP * i, GEAR, GEAR), {"id": id} if id != &"" else {})
	for i in ItemDB.COSMETIC_SLOTS.size():
		var slot := ItemDB.COSMETIC_SLOTS[i]
		var id := w.item_in(slot)
		_add("look", slot, Rect2(STAGE_RECT.position.x + (LOOK + 20.0) * i, LOOK_Y, LOOK, LOOK), {"id": id} if id != &"" else {})
	_add("eye", null, Rect2(GEAR_RIGHT, LOOK_Y + 12.0, GEAR, 56.0))
	_add("bag", null, Rect2(GRID - Vector2(18, 18), Vector2(STEP.x * COLUMNS + 22.0, STEP.y * 5 + 25.0)))
	for i in TABS.size():
		_add("tab", i, Rect2(RIGHT - 18.0 + 148.0 * i, 172.0, 144.0, 56.0))
	_add("close", null, Rect2(1540, 160, 142, 50))
	match tab:
		InventoryWindow.Tab.BAG:
			for i in maxi(b.cells.size(), b.slots()):
				_add("cell", i, _cell_rect(i), _held(b.cells[i]))
			_add("sort", null, Rect2(1526, FOOT_Y - 2.0, 142, 50))
		InventoryWindow.Tab.MATERIALS:
			var n := 0
			for i in b.cells.size():
				if not b.cells[i].is_empty() and ItemDB.type(b.cells[i].id) in ["material", "salvage"]:
					_add("cell", i, _cell_rect(n), _held(b.cells[i]))
					n += 1
		InventoryWindow.Tab.QUEST:
			var n := 0
			for id: StringName in b.quest_items:
				_add("quest", id, _cell_rect(n), {"id": id, "n": b.quest_items[id]})
				n += 1
		InventoryWindow.Tab.LOOKS:
			var all := Wardrobe.all()
			all.sort_custom(func(x: StringName, y: StringName) -> bool:
				return ItemDB.COSMETIC_SLOTS.find(ItemDB.slot(x)) < ItemDB.COSMETIC_SLOTS.find(ItemDB.slot(y)))
			for i in all.size():
				_add("card", all[i], Rect2(GRID + Vector2((CARD.x + 14.0) * (i % 2), (CARD.y + 12.0) * (i / 2)), CARD), {"id": all[i], "locked": not w.is_unlocked(all[i])})
	if not window.asking.is_empty():
		var c := FRAME.get_center()
		_add("veil", null, Rect2(0, 0, 1920, 1080))
		_add("yes", null, Rect2(c + Vector2(-216, 30), Vector2(204, 56)))
		_add("no", null, Rect2(c + Vector2(12, 30), Vector2(204, 56)))


static func _held(cell: Dictionary) -> Dictionary:
	return {} if cell.is_empty() else {"id": cell.id, "n": cell.n}


## Five rows of six; what a smaller bag no longer has room for goes on below, still in reach.
static func _cell_rect(i: int) -> Rect2:
	return Rect2(GRID + STEP * Vector2(i % COLUMNS, i / COLUMNS), Vector2(CELL, CELL))


# ---------------------------------------------------------------- drawing
static func draw_slot(on: CanvasItem, r: Rect2, tint := Color.WHITE) -> void:
	if _slot_box == null:
		_slot_box = StyleBoxTexture.new()
		_slot_box.texture = preload("res://assets/ui/inventory/slot.png")
		_slot_box.set_texture_margin_all(20.0)
	_slot_box.modulate_color = tint
	_slot_box.draw(on.get_canvas_item(), r)


static func draw_item(on: CanvasItem, id: StringName, r: Rect2, tint := Color.WHITE) -> void:
	if ItemDB.row(id).get("portrait", false):
		on.draw_texture_rect(HudKit.PORTRAIT, r.grow(-r.size.x * 0.06), false, tint)
		return
	on.draw_texture_rect_region(ATLAS, r.grow(-r.size.x * 0.09), ItemDB.icon_region(id), tint)


static func draw_rarity(on: CanvasItem, id: StringName, r: Rect2, dim := false) -> void:
	if ItemDB.type(id) != "gear":
		return
	var tint := ItemDB.rarity_color(id).lightened(0.35) if ItemDB.rarity(id) in ["crimson", "gilded"] else Color.WHITE
	if ItemDB.rarity(id) == "blank":  # the plain one stays behind the rare ones
		tint = Color(0.56, 0.52, 0.56)
	if dim:
		tint = tint.darkened(0.45)
	on.draw_texture_rect_region(ATLAS, r, Rect2(RARITY_FRAME[ItemDB.rarity(id)], Vector2(128, 128)), tint)


## Whether the thing being dragged may go here.
func _takes(s: Dictionary) -> bool:
	var d := window.drag
	if d.is_empty():
		return false
	match s.kind:
		"gear": return d.kind == "cell" and ItemDB.type(d.id) == "gear" and ItemDB.slot(d.id) == s.key and Game.wear_problem(d.id) == ""
		"look": return d.kind == "card" and ItemDB.slot(d.id) == s.key
		"stage":
			var type := ItemDB.type(d.id)
			return d.kind == "card" or (d.kind == "cell" and ((type == "gear" and Game.wear_problem(d.id) == "") or type in ["potion", "food"]))
	return false


## A stack held outside the window: letting go asks to throw it away.
func _throwing() -> bool:
	return window.drag.get("kind") == "cell" and not FRAME.has_point(_at)


## An outline that follows the slots' cut corners.
func _ring(r: Rect2, color: Color, wide: float) -> void:
	var a := r.position
	var b := r.end
	var c := r.size.x * 0.13
	draw_polyline([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y),
			Vector2(a.x, b.y - c), Vector2(a.x, a.y + c), Vector2(a.x + c, a.y)], color, wide, true)


## The slots a tab has no use for now, and the odd place after the last bag slot.
func _spare_slots() -> void:
	if tab == InventoryWindow.Tab.BAG:
		draw_slot(self, _cell_rect(29), Color(0.4, 0.37, 0.45, 0.5))
		HudKit.picture(self, HudKit.GEM, _cell_rect(29).get_center(), 34.0, Color(1, 1, 1, 0.45))
	elif tab in [InventoryWindow.Tab.MATERIALS, InventoryWindow.Tab.QUEST]:
		for i in range(spots.filter(func(s: Dictionary) -> bool: return s.kind in ["cell", "quest"]).size(), 30):
			draw_slot(self, _cell_rect(i), Color(0.6, 0.56, 0.65, 0.5))


func _draw() -> void:
	if window == null or _hero == null:
		return
	_layout()  # a click may have changed the tab since
	var words := HudKit.Words.new()
	var filled := spots.filter(func(s: Dictionary) -> bool: return s.has("id") and s.kind in ["cell", "gear", "look", "quest"])
	# cloth tabs, dyed
	for s in spots:
		if s.kind == "tab":
			_flap(s, words)
	# trays
	for s in spots:
		if s.kind in ["cell", "gear", "look", "quest"]:
			draw_slot(self, s.rect)
	_spare_slots()
	if tab == InventoryWindow.Tab.BAG:
		for i in range(Game.bag().slots(), 29):
			draw_slot(self, _cell_rect(i), Color(0.55, 0.52, 0.6, 0.55))
	elif tab == InventoryWindow.Tab.LOOKS:
		for s in spots:
			if s.kind == "card":
				_card(s, words)
	# rarity light, then the pictures
	for s in filled:
		if ItemDB.type(s.id) == "gear" and ItemDB.rarity(s.id) != "blank":
			draw_rect((s.rect as Rect2).grow(-s.rect.size.x * 0.1), Color(ItemDB.rarity_color(s.id), 0.12 if _unfit(s) else 0.38))
	for s in spots:
		if s.kind in ["gear", "look"] and not s.has("id"):
			draw_item(self, &"sec_t1_driftwood_knot" if s.key == &"shield" and _hero.role == Hero.Role.SWORDSMAN else GHOST[s.key], (s.rect as Rect2).grow(-6.0), Color(0.62, 0.5, 0.52, 0.26))
	for s in filled:
		var held: bool = window.drag.get("kind") == s.kind and window.drag.get("key") == s.key
		draw_item(self, s.id, s.rect, Color(1, 1, 1, 0.28) if held else (Color(0.6, 0.55, 0.6) if _unfit(s) else Color.WHITE))
	for s in filled:
		draw_rarity(self, s.id, s.rect, _unfit(s))
		if s.kind == "quest":
			draw_texture_rect_region(ATLAS, Rect2(s.rect.position + Vector2(11, 10), Vector2(24, 30)), QUEST_MARK)
	if tab == InventoryWindow.Tab.BAG:
		for i in range(Game.bag().slots(), 29):
			HudKit.picture(self, HudKit.LOCK, _cell_rect(i).get_center(), 40.0, Color(1, 1, 1, 0.5))
	# light on what the mouse or a drag points at
	for s in spots:
		if _takes(s):
			if s.kind == "stage":
				draw_rect((s.rect as Rect2).grow(4.0), HudKit.GOLD, false, 3.0)
				continue
			_ring((s.rect as Rect2).grow(2.0), HudKit.GOLD, 3.5)
			draw_rect((s.rect as Rect2).grow(-9.0), Color(HudKit.GOLD, 0.16))
	if hot.get("kind") in ["cell", "gear", "look", "quest"]:
		draw_rect((hot.rect as Rect2).grow(-9.0), Color(HudKit.GOLD, 0.13))
		_ring((hot.rect as Rect2).grow(-1.0), HudKit.GOLD, 2.5)
	for s in filled:
		_marks(s, words)
	_hero_side(words)
	_bag_side(words)
	words.draw(self)
	if _hurt > 0.0:
		for i in 4:
			draw_rect(FRAME.grow(-8.0 - i * 5.0), Color(HudKit.HP, _hurt * (0.8 - i * 0.18)), false, 5.0)
	if not window.asking.is_empty():
		_question()


## Another class's piece, or one of a level he hasn't reached.
func _unfit(s: Dictionary) -> bool:
	return s.kind == "cell" and ItemDB.type(s.id) == "gear" and Game.wear_problem(s.id) != ""


func _marks(s: Dictionary, words: HudKit.Words) -> void:
	var r: Rect2 = s.rect
	if s.get("n", 1) > 1:
		words.add(str(s.n), r.end - Vector2(13, 21), 21, HudKit.PAPER, 2, true, 7)
	if ItemDB.type(s.id) == "gear" and s.kind == "cell":
		words.add("T%d" % ItemDB.tier(s.id), Vector2(r.position.x + 14.0, r.end.y - 21.0), 16, HudKit.MUTED, 0, true, 6)
	if s.kind == "cell" and s.id == Game.bag().potion_pin:
		HudKit.keycap(self, r.position + Vector2(r.size.x - 20.0, 20.0), Controls.key_label(&"use_potion"), HudKit.GOLD, 16, 40.0, words)
	var wait: float = _hero.potion_cd if ItemDB.type(s.id) == "potion" else (_hero.meal_cd if ItemDB.type(s.id) == "food" else 0.0)
	if wait > 0.0 and s.kind == "cell":
		draw_rect(r.grow(-10.0), Color(HudKit.DARK, 0.62))
		words.add(str(ceili(wait)), r.get_center(), 32, HudKit.PAPER, 1, true, 8)


func _flap(s: Dictionary, words: HudKit.Words) -> void:
	if _flap_box == null:
		_flap_box = StyleBoxTexture.new()
		_flap_box.texture = FLAP
		_flap_box.set_texture_margin_all(22.0)
		_flap_box.texture_margin_bottom = 2.0
	var on: bool = s.key == tab
	var lit: bool = hot.get("kind") == "tab" and hot.get("key") == s.key
	var r: Rect2 = s.rect
	if not on:
		r = Rect2(r.position + Vector2(0, 8), r.size - Vector2(0, 8))
	_flap_box.modulate_color = Color("cf4a41") if on else (Color("8d4a50") if lit else Color("66414d"))
	_flap_box.draw(get_canvas_item(), r)
	words.add(TABS[s.key], r.get_center() + Vector2(0, 2), 20, HudKit.PAPER if on or lit else HudKit.MUTED, 1, true, 5, r.size.x - 18.0)


func _card(s: Dictionary, words: HudKit.Words) -> void:
	var r: Rect2 = s.rect
	var worn: bool = Game.wardrobe().item_in(ItemDB.slot(s.id)) == s.id
	var lit: bool = hot.get("kind") == "card" and hot.get("key") == s.key
	draw_rect(r, Color("5b2f35c0") if worn else Color("2a2029d0"))
	draw_rect(r, HudKit.GOLD if worn or lit else HudKit.STITCH, false, 2.0)
	var pic := Rect2(r.position + Vector2(11, 13), Vector2(CELL, CELL))
	draw_slot(self, pic)
	draw_item(self, s.id, pic, Color(0.42, 0.4, 0.48) if s.locked else Color.WHITE)
	if s.locked:
		HudKit.picture(self, HudKit.LOCK, pic.get_center(), 42.0)
	var x := pic.end.x + 14.0
	var wide := r.end.x - x - 10.0
	words.add(ItemDB.title(s.id), Vector2(x, r.position.y + 34.0), 20, HudKit.DIM if s.locked else HudKit.PAPER, 0, true, 0, wide)
	words.add(ItemDB.SLOT_NAMES[ItemDB.slot(s.id)], Vector2(x, r.position.y + 62.0), 17, HudKit.MUTED, 0, false, 0, wide)
	var state: String = ItemDB.row(s.id).source if s.locked else ("Worn" if worn else "Right-click to wear")
	words.add(state, Vector2(x, r.position.y + 98.0), 17, HudKit.GOLD if worn or s.locked else HudKit.MUTED, 0, worn, 0, wide)


func _hero_side(words: HudKit.Words) -> void:
	for s in spots:
		if s.kind == "gear":
			words.add(ItemDB.SLOT_NAMES[s.key], Vector2(s.rect.get_center().x, s.rect.end.y + 16.0), 17, HudKit.PAPER if s.has("id") else HudKit.MUTED, 1, true, 5)
		elif s.kind == "look":
			words.add("Skin" if s.key == &"weapon_skin" else ItemDB.SLOT_NAMES[s.key], Vector2(s.rect.get_center().x, s.rect.end.y + 15.0), 17,
					HudKit.PAPER if s.has("id") else HudKit.MUTED, 1, true, 5)
	words.add("Looks", Vector2(GEAR_LEFT + GEAR * 0.5, LOOK_Y + 28.0), 23, HudKit.PAPER, 1, true, 6)
	words.add("no stats", Vector2(GEAR_LEFT + GEAR * 0.5, LOOK_Y + 54.0), 16, HudKit.MUTED, 1, false, 4)
	# who he is, on the deck's edge
	var plate := Rect2(STAGE_RECT.get_center().x - 140.0, STAGE_RECT.end.y - 22.0, 280.0, 44.0)
	HudKit.frame(self, &"strap", plate, 13.0)
	words.add("%s  ·  Level %d" % [ROLES[_hero.role], Game.progress().level], plate.get_center(), 21, HudKit.GOLD, 1, true, 0, 256.0)
	# the helmet's switch
	var eye: Rect2 = spot("eye").rect
	var on := Game.wardrobe().show_helmet
	HudKit.frame(self, &"strap", eye, 13.0)
	if hot.get("kind") == "eye":
		draw_rect(eye.grow(-5.0), Color(HudKit.GOLD, 0.18))
	words.add("Helmet", eye.get_center() - Vector2(0, 11), 16, HudKit.PAPER, 1, true)
	words.add("shown" if on else "hidden", eye.get_center() + Vector2(0, 11), 16, HudKit.JADE if on else HudKit.MUTED, 1, true)
	# totals
	var strip := Rect2(GEAR_LEFT, TOTALS_Y - 28.0, GEAR_RIGHT + GEAR - GEAR_LEFT, 58.0)
	draw_rect(strip, Color("140f18b8"))
	draw_rect(strip, HudKit.STITCH, false, 2.0)
	var x := strip.position.x
	var wides := [124.0, 104.0, 88.0, 64.0, 136.0, 96.0]
	for i in totals.size():
		if i > 0:
			draw_rect(Rect2(x, strip.position.y + 10.0, _line, strip.size.y - 20.0), Color(HudKit.STITCH, 0.8))
		words.add(totals[i][0], Vector2(x + wides[i] * 0.5, strip.position.y + 17.0), 16, HudKit.MUTED, 1, false)
		words.add(totals[i][1], Vector2(x + wides[i] * 0.5, strip.position.y + 39.0), 21, HudKit.ROSE if i == 0 and _hero.hp <= _hero.max_hp * LOW_HP else HudKit.PAPER, 1, true, 0, wides[i] - 10.0)
		x += wides[i]


func _bag_side(words: HudKit.Words) -> void:
	var close: Rect2 = spot("close").rect
	_button(close, "Close", "close", words, Controls.key_label(&"inventory"))
	var b := Game.bag()
	HudKit.picture(self, HudKit.COIN, Vector2(RIGHT + 6.0, FOOT_Y + 23.0), 38.0)
	words.add(HudKit.number(Game.progress().coins), Vector2(RIGHT + 32.0, FOOT_Y + 23.0), 25, HudKit.GOLD, 0, true, 5)
	var full := b.first_free() < 0
	match tab:
		InventoryWindow.Tab.BAG, InventoryWindow.Tab.MATERIALS:
			words.add("%d / %d slots" % [b.used(), b.slots()], Vector2(1300, FOOT_Y + 23.0), 21, HudKit.ROSE if full else HudKit.PAPER, 1, true, 5)
		InventoryWindow.Tab.QUEST:
			words.add("Quest items take no slots", Vector2(1300, FOOT_Y + 23.0), 20, HudKit.MUTED, 1, false, 5)
		InventoryWindow.Tab.LOOKS:
			var open := Wardrobe.all().filter(Game.wardrobe().is_unlocked).size()
			words.add("%d of %d unlocked" % [open, Wardrobe.all().size()], Vector2(1300, FOOT_Y + 23.0), 21, HudKit.PAPER, 1, true, 5)
	if tab == InventoryWindow.Tab.BAG:
		_button(spot("sort").rect, "Sort", "sort", words)
	var empty := ""
	if tab == InventoryWindow.Tab.MATERIALS and spot("cell").is_empty():
		empty = "No materials or salvage yet"
	elif tab == InventoryWindow.Tab.QUEST and spot("quest").is_empty():
		empty = "No quest items right now"
	if empty != "":
		words.add(empty, Vector2(RIGHT + STEP.x * COLUMNS * 0.5 - 7.0, GRID.y + 280.0), 24, HudKit.MUTED, 1, false, 5)
	var hint := "Let go to throw it away" if _throwing() else message
	if hint == "":
		hint = {InventoryWindow.Tab.BAG: "Drag to move or wear   ·   Right-click to wear or use   ·   Drag out to throw away",
				InventoryWindow.Tab.LOOKS: "A look covers your gear and changes no stats"}.get(tab, "")
	words.add(hint, Vector2(RIGHT + STEP.x * COLUMNS * 0.5 - 7.0, TOTALS_Y + 11.0), 22 if message != "" or _throwing() else 18,
			HudKit.ROSE if _throwing() or (message != "" and _bad) else (HudKit.PAPER if message != "" else HudKit.MUTED), 1, message != "", 5, 760.0)


func _button(r: Rect2, line: String, kind: String, words: HudKit.Words, key := "") -> void:
	HudKit.frame(self, &"strap", r, 15.0)
	if hot.get("kind") == kind:
		draw_rect(r.grow(-5.0), Color(HudKit.GOLD, 0.19))
	if key == "":
		words.add(line, r.get_center(), 21, HudKit.PAPER, 1, true)
		return
	words.add(line, Vector2(r.position.x + 20.0, r.get_center().y), 21, HudKit.PAPER, 0, true)
	HudKit.keycap(self, Vector2(r.end.x - 36.0, r.get_center().y), key, HudKit.GOLD, 18, 50.0, words)


func _question() -> void:
	var c := FRAME.get_center()
	var card := Rect2(c - Vector2(290, 116), Vector2(580, 232))
	draw_rect(Rect2(0, -20, 1920, 1120), Color(HudKit.DARK, 0.6))
	HudKit.frame(self, &"panel", card, 30.0)
	draw_rect(card.grow(-15.0), Color("1f1a22c0"))
	var words := HudKit.Words.new()
	var n: int = window.asking.n
	words.add("Throw away %s%s?" % [ItemDB.title(window.asking.id), "  ×%d" % n if n > 1 else ""], c - Vector2(0, 62), 27,
			ItemDB.rarity_color(window.asking.id) if ItemDB.type(window.asking.id) == "gear" else HudKit.PAPER, 1, true, 0, 520.0)
	words.add("It can't be brought back.", c - Vector2(0, 22), 19, HudKit.MUTED, 1)
	_button(spot("yes").rect, "Throw away", "yes", words)
	draw_rect((spot("yes").rect as Rect2).grow(-6.0), Color("b23a34b0"))
	_button(spot("no").rect, "Keep", "no", words)
	words.draw(self)
