class_name QuestWindow
extends CanvasLayer
## The quest log (J): what is under way on the left, the chosen one's steps on the right, and the papers
## he has read. A click on a quest puts it on the tracker. J, Esc or the button closes it.

const GROUP := &"quest_window"
const FRAME := Rect2(330, 116, 1260, 836)
const LIST := Rect2(376, 212, 420, 640)
const TEXT_X := 850.0
const TEXT_WIDE := 690.0
const GIVERS := {"haru": "Old Haru", "ren": "Ren", "yuzu": "Yuzu", "sachi": "Sachi", "issei": "Issei", "shiori": "Shiori"}
## Papers: what must have happened, the title, and what is on it.
const PAPERS := [
	["flag:note", "The note from the boat", ""],
	["flag:read_page", "The cut page", "Outbound: two. I did not ask their names.\n\nAsk."],
	["flag:stones", "The ferry timetable", "Outward, on the ebb. Homeward, on the flood.\nBoats wait for no one but the old.\nNo fish in the seats.\n\nThe bell is rung while any boat is out."],
	["flag:leaf", "The letter behind the torii", ""],
]

var page: Control
var chosen := ""  ## a quest's key, or "paper:<n>"
var _rows: Array[Dictionary] = []  ## {"key", "rect", "title", "done", "head"}
var _hot := ""
var _press := ""


func _ready() -> void:
	layer = 24
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.mouse_force_pass_scroll_events = false
	page.gui_input.connect(_on_gui_input)
	page.draw.connect(_draw_page)
	add_child(page)
	visible = false


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


func open() -> void:
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	if visible or hero == null or hero.state == Hero.State.DEAD or get_tree().paused or Game.hero_held:
		return
	Game.close_modals(self)
	visible = true
	Game.register_mouse_blocker(GROUP, true)
	if not Game.story.is_active(chosen):
		chosen = Game.story.tracked
	_list()


func close() -> void:
	if visible:
		visible = false
		Game.register_mouse_blocker(GROUP, false)


static func title(key: String) -> String:
	return DataDB.table(&"quests").quests[StoryLog.quest(key).id].title


func _list() -> void:
	_rows.clear()
	var story := Game.story
	var y := LIST.position.y
	for part: Array in [["Under way", func(k: String) -> bool: return story.is_active(k)], ["Finished", func(k: String) -> bool: return story.is_done(k)]]:
		var keys := StoryLog.table().keys().filter(part[1])
		if not keys.is_empty():
			_rows.append({"key": "", "title": part[0], "rect": Rect2(LIST.position.x, y, LIST.size.x, 34), "done": false})
			y += 36
		for key: String in keys:
			_rows.append({"key": key, "title": title(key), "rect": Rect2(LIST.position.x, y, LIST.size.x, 36), "done": part[0] == "Finished"})
			y += 38
	var head := true
	for i in PAPERS.size():
		if story.holds(PAPERS[i][0]):
			if head:
				_rows.append({"key": "", "title": "Papers", "rect": Rect2(LIST.position.x, y, LIST.size.x, 34), "done": false})
				y += 36
				head = false
			_rows.append({"key": "paper:%d" % i, "title": PAPERS[i][1], "rect": Rect2(LIST.position.x, y, LIST.size.x, 36), "done": false})
			y += 38
	page.queue_redraw()


static func paper_text(i: int) -> String:
	match i:
		0: return SeaGate.note_text(Game.story.holds("flag:leaf"))
		3: return SeaGate.LETTER
	return PAPERS[i][2]


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"quest_log"):
		if get_tree().paused or (Game.is_modal_open() and not visible and Game.hero_held):
			return
		if visible:
			close()
		else:
			open()
	elif visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


static func _close_rect() -> Rect2:
	return Rect2(FRAME.end.x - 200, FRAME.end.y - 72, 156, 46)


func _at(p: Vector2) -> String:
	if _close_rect().has_point(p):
		return "close"
	for r in _rows:
		if r.key != "" and r.rect.has_point(p):
			return r.key
	return ""


func _on_gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var at := _at(mouse.position)
	var click := event as InputEventMouseButton
	if click == null:
		if at != _hot:
			_hot = at
			page.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if at != "" else Control.CURSOR_ARROW
			page.queue_redraw()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press = at
		elif at == _press and at == "close":
			close()
		elif at == _press and at != "":
			chosen = at
			Game.story.track(at)
			page.queue_redraw()


func _draw_page() -> void:
	var words := HudKit.Words.new()
	page.draw_rect(Rect2(Vector2.ZERO, page.size), Color("0c0d1ac9"))
	HudKit.frame(page, &"panel", FRAME, 34.0)
	page.draw_rect(Rect2(820, 206, 2, 650), Color(HudKit.STITCH, 0.6))
	words.add("Quests", Vector2(FRAME.position.x + 46, 162), 34, HudKit.GOLD, 0, true)
	for r in _rows:
		var box: Rect2 = r.rect
		if r.key == "":
			words.add(r.title, Vector2(box.position.x, box.get_center().y), 18, HudKit.MUTED, 0, true)
			continue
		if r.key == chosen or r.key == _hot:
			page.draw_rect(box, Color(HudKit.GOLD, 0.2 if r.key == chosen else 0.1))
		if r.key == Game.story.tracked:
			HudKit.picture(page, HudKit.GEM, Vector2(box.position.x + 14, box.get_center().y), 22.0)
		words.add(r.title, Vector2(box.position.x + 32, box.get_center().y), 22, HudKit.DIM if r.done else HudKit.PAPER, 0, true, 0, box.size.x - 40.0)
	if _rows.is_empty():
		words.add("Nothing yet.", LIST.position + Vector2(0, 20), 22, HudKit.MUTED)
	if chosen.begins_with("paper:"):
		_draw_paper(words)
	elif chosen != "":
		_draw_quest(words)
	HudKit.frame(page, &"strap", _close_rect(), 12.0)
	words.add("Close", _close_rect().get_center(), 22, HudKit.GOLD if _hot == "close" else HudKit.PAPER, 1, true)
	words.draw(page)


func _draw_paper(words: HudKit.Words) -> void:
	var y := 226.0
	words.add(PAPERS[int(chosen.trim_prefix("paper:"))][1], Vector2(TEXT_X, y), 28, HudKit.GOLD, 0, true)
	y += 50.0
	for line in HudKit.wrap(paper_text(int(chosen.trim_prefix("paper:"))), 22, TEXT_WIDE):
		words.add(line, Vector2(TEXT_X, y), 22, HudKit.PAPER)
		y += 33.0


func _draw_quest(words: HudKit.Words) -> void:
	var story := Game.story
	var q := StoryLog.quest(chosen)
	var pay: Dictionary = DataDB.table(&"quests").quests[q.id].rewards
	var y := 226.0
	words.add(title(chosen), Vector2(TEXT_X, y), 28, HudKit.GOLD, 0, true, 0, TEXT_WIDE)
	words.add("For %s" % GIVERS.get(q.giver, q.giver), Vector2(TEXT_X, y + 34), 18, HudKit.MUTED)
	y += 78.0
	for line in HudKit.wrap(story.fill(q.about), 21, TEXT_WIDE):
		words.add(line, Vector2(TEXT_X, y), 21, HudKit.PAPER)
		y += 31.0
	y += 18.0
	var now: int = (q.steps as Array).size() if story.is_done(chosen) else (int(story.active[chosen].step) if story.is_active(chosen) else -1)
	for i in (q.steps as Array).size():
		if i > now:
			break  # what comes next stays unsaid
		var lit := i == now
		words.add("✓" if not lit else "◆", Vector2(TEXT_X, y), 20, HudKit.JADE if not lit else HudKit.GOLD, 0, true)
		for line in HudKit.wrap(q.steps[i].label, 21, TEXT_WIDE - 34.0, lit):
			words.add(line, Vector2(TEXT_X + 30, y), 21, HudKit.PAPER if lit else HudKit.DIM, 0, lit)
			y += 30.0
		if lit:
			for g in story.parts(chosen):
				if g.label != "":
					words.add("%s  %s" % [g.label, "done" if g.have >= g.want else "%d / %d" % [g.have, g.want]], Vector2(TEXT_X + 48, y), 19, HudKit.JADE if g.have >= g.want else HudKit.MUTED)
					y += 28.0
	var gives: Array[String] = ["%s EXP" % HudKit.number(int(pay.exp)), "%d coins" % int(pay.coins)]
	var gifts: Dictionary = q.items.duplicate()
	gifts.merge(q.class_items.get(str(story.flag("class")), {}))
	for id: String in gifts:
		gives.append(ItemDB.title(StringName(id)) + (" ×%d" % int(gifts[id]) if int(gifts[id]) > 1 else ""))
	var bottom := 850.0
	var lines := HudKit.wrap("Reward:  " + "  ·  ".join(gives), 19, 480.0)
	for i in lines.size():
		words.add(lines[i], Vector2(TEXT_X, bottom + 30.0 - (lines.size() - 1 - i) * 27.0), 19, HudKit.GOLD)
