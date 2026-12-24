class_name ShopWindow
extends CanvasLayer
## Old Haru's shop: buying, selling and reforging on one leather page. Each row is a thing and its price;
## a click trades one. Esc, F or its button closes it.

const GROUP := &"shop_window"
const FRAME := Rect2(400, 116, 1120, 836)
const ROWS := 9
const ROW := 66.0
const TOP := 268.0
const TABS := ["Buy", "Sell", "Reforge"]

var tab := 0
var rows: Array[Dictionary] = []  ## what the page lists: {"id", "title", "note", "price", "problem", "n", "cell"}
var _page: Control
var _scroll := 0
var _hot := -1  ## a row, or 100 + a tab, or 200 for the close button
var _line := ""
var _bad := false
var _press := -1


func _ready() -> void:
	layer = 24
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_page.mouse_force_pass_scroll_events = false
	_page.gui_input.connect(_on_gui_input)
	_page.draw.connect(_draw_page)
	add_child(_page)
	visible = false


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


func open() -> void:
	Game.close_modals(self)
	visible = true
	Game.register_mouse_blocker(GROUP, true)
	_line = ""
	show_tab(0)


func close() -> void:
	if visible:
		visible = false
		Game.register_mouse_blocker(GROUP, false)


func show_tab(which: int) -> void:
	tab = which
	_scroll = 0
	refresh()


func refresh() -> void:
	rows.clear()
	match tab:
		0:
			for w in Shop.wares():
				rows.append({"id": w.id, "title": Shop.title(w), "note": _note(w.id), "price": w.price, "problem": w.problem})
		1:
			var cells := Game.story_bag.cells
			for i in cells.size():
				if not cells[i].is_empty() and ItemDB.sell_price(cells[i].id) > 0:
					rows.append({"id": cells[i].id, "title": ItemDB.title(cells[i].id), "note": "Right click sells all" if cells[i].n > 1 else "", "price": ItemDB.sell_price(cells[i].id), "problem": "", "n": cells[i].n, "cell": i})
		2:
			for r in Shop.reforges():
				rows.append({"id": r.id, "title": "%s into %s" % [ItemDB.title(r.id), ItemDB.title(r.to)], "note": "With %d ingots" % r.ingots if r.ingots > 0 else _note(r.to), "price": r.price, "problem": r.problem})
	_scroll = clampi(_scroll, 0, maxi(rows.size() - ROWS, 0))
	_page.queue_redraw()


static func _note(id: StringName) -> String:
	if not ItemDB.has(id):
		return "Your bag grows"
	var s := InventoryTip.shown_stats(id)
	var out: Array[String] = []
	for stat: String in s:
		out.append("%s %s" % [InventoryTip.LABELS[stat], InventoryTip.stat_text(stat, float(s[stat]))])
	if ItemDB.row(id).has("heal_percent"):
		out.append("Heals %d%% of max HP, half at once" % int(ItemDB.row(id).heal_percent))
	var lvl := int(ItemDB.row(id).get("level", 1)) if ItemDB.row(id).get("level") != null else 1
	if lvl > 1:
		out.append("Level %d" % lvl)
	return "  ·  ".join(out)


func trade(i: int, all := false) -> void:
	if i < 0 or i >= rows.size():
		return
	var r := rows[i]
	var problem := ""
	var done := ""
	match tab:
		0:
			problem = Shop.buy(r.id)
			done = "Bought: %s" % r.title
		1:
			problem = Shop.sell(r.cell, all)
			done = "Sold: %s" % r.title
		2:
			problem = Shop.reforge(r.id)
			done = "Haru hands it back, still warm"
	_bad = problem != ""
	_line = problem if _bad else done
	refresh()


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact"):
		close()
		get_viewport().set_input_as_handled()


static func _tab_rect(i: int) -> Rect2:
	return Rect2(FRAME.position.x + 44 + i * 178, 196, 166, 46)


static func _close_rect() -> Rect2:
	return Rect2(FRAME.end.x - 200, FRAME.end.y - 72, 156, 46)


static func _row_rect(i: int) -> Rect2:
	return Rect2(FRAME.position.x + 40, TOP + i * ROW, FRAME.size.x - 80, ROW - 6)


func _spot(at: Vector2) -> int:
	for i in TABS.size():
		if _tab_rect(i).has_point(at):
			return 100 + i
	if _close_rect().has_point(at):
		return 200
	for i in mini(ROWS, rows.size() - _scroll):
		if _row_rect(i).has_point(at):
			return i + _scroll
	return -1


func _on_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null:
		_hover(_spot((event as InputEventMouse).position) if event is InputEventMouse else -1)
		return
	if click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		if click.pressed:
			_scroll = clampi(_scroll + (1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(rows.size() - ROWS, 0))
			_page.queue_redraw()
		return
	var at := _spot(click.position)
	if click.pressed:  # it acts on release: closing on the press would hand it to the hero
		_press = at
	elif at == _press and at >= 0:
		if at == 200:
			close()
		elif at >= 100:
			_line = ""
			show_tab(at - 100)
		else:
			trade(at, click.button_index == MOUSE_BUTTON_RIGHT)


func _hover(at: int) -> void:
	if at != _hot:
		_hot = at
		_page.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if at >= 0 else Control.CURSOR_ARROW
		_page.queue_redraw()


func _process(_delta: float) -> void:
	if not visible:
		return
	var h := get_tree().get_first_node_in_group("hero") as Hero
	if h == null or h.state == Hero.State.DEAD:
		close()


func _draw_page() -> void:
	var words := HudKit.Words.new()
	_page.draw_rect(Rect2(Vector2.ZERO, _page.size), Color("0c0d1ac9"))
	HudKit.frame(_page, &"panel", FRAME, 34.0)
	words.add("Old Haru's shop", Vector2(FRAME.position.x + 46, 162), 34, HudKit.GOLD, 0, true)
	HudKit.picture(_page, HudKit.COIN, Vector2(FRAME.end.x - 170, 162), 34.0)
	words.add(HudKit.number(Game.story_progress.coins), Vector2(FRAME.end.x - 146, 162), 26, HudKit.PAPER, 0, true)
	for i in TABS.size():
		HudKit.frame(_page, &"strap", _tab_rect(i), 12.0)
		words.add(TABS[i], _tab_rect(i).get_center(), 22, HudKit.GOLD if i == tab or _hot == 100 + i else HudKit.MUTED, 1, true)
	for i in mini(ROWS, rows.size() - _scroll):
		var r := rows[i + _scroll]
		var box := _row_rect(i)
		_page.draw_rect(box, Color(HudKit.GOLD, 0.16) if _hot == i + _scroll else Color(HudKit.DARK, 0.45))
		var pic := Rect2(box.position + Vector2(8, 4), Vector2(52, 52))
		if ItemDB.has(r.id):
			InventoryPage.draw_item(_page, r.id, pic)
		var off: bool = r.problem != ""
		words.add(r.title + ("  ×%d" % r.n if r.get("n", 1) > 1 else ""), Vector2(box.position.x + 74, box.position.y + (19 if r.note != "" else 30)), 22, HudKit.DIM if off else HudKit.PAPER, 0, true, 0, 660.0)
		if r.note != "":
			words.add(r.note, Vector2(box.position.x + 74, box.position.y + 43), 17, HudKit.MUTED, 0, false, 0, 660.0)
		HudKit.picture(_page, HudKit.COIN, Vector2(box.end.x - 88, box.get_center().y - (9 if off else 0)), 24.0)
		words.add(HudKit.number(r.price), Vector2(box.end.x - 70, box.get_center().y - (9 if off else 0)), 22, HudKit.DIM if off else HudKit.GOLD, 0, true)
		if off:
			words.add(r.problem, Vector2(box.end.x - 14, box.end.y - 13), 16, HudKit.ROSE, 2)
	if rows.is_empty():
		words.add(["Come back when the book says so.", "Nothing here he'd pay for.", "Bring him Tier 2 gear, and wear it."][tab], FRAME.get_center(), 24, HudKit.MUTED, 1)
	if rows.size() > ROWS:
		words.add("%d to %d of %d, wheel for more" % [_scroll + 1, mini(_scroll + ROWS, rows.size()), rows.size()], Vector2(FRAME.end.x - 44, 219), 17, HudKit.MUTED, 2)
	words.add(_line, Vector2(FRAME.position.x + 46, FRAME.end.y - 49), 22, HudKit.ROSE if _bad else HudKit.JADE, 0, true, 0, 820.0)
	HudKit.frame(_page, &"strap", _close_rect(), 12.0)
	words.add("Close", _close_rect().get_center(), 22, HudKit.GOLD if _hot == 200 else HudKit.PAPER, 1, true)
	words.draw(_page)
