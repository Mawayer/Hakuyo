class_name MapWindow
extends CanvasLayer
## The island's painted map (M): where he is, the lanterns, and what the quests ask for. A click on a burning lantern
## takes him there, out of combat; a click on a quest's mark puts it on the tracker. M, Esc or the button closes it.

const GROUP := &"map_window"
const MAP := Rect2(240, 118, 1440, 810)
const FRAME := Rect2(214, 92, 1492, 862)
const LEGEND := Rect2(1010, 746, 420, 130)
const NAMES := [["Shipwreck Beach", Vector2(36, -3)], ["Haru's Landing", Vector2(98, -7)], ["South-West Meadow", Vector2(50, -78)],
		["Pine Shore Shrine", Vector2(127, -132)], ["Shrine Forest", Vector2(60, -184)], ["Standing Stones", Vector2(186, -179)],
		["Volcanic Terraces", Vector2(264, -160)], ["The Sea-Gate", Vector2(254, -63)]]
const REACH := 26.0  ## px from a mark's middle that still count as on it

var story_world: StoryWorld
var page: Control
var marks: Array[Dictionary] = []  ## {"kind": "lantern" or "errand", "at": on the screen, "mark", "title", "lines", "id"}
var hot := -1  ## the mark under the cursor
var _over: Control
var _t := 0.0


func _ready() -> void:
	layer = 24
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	page = _layer(_draw_page)
	page.mouse_force_pass_scroll_events = false
	page.gui_input.connect(_on_gui_input)
	_over = _layer(_draw_over)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func _layer(paint: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(paint)
	add_child(c)
	return c


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


func open() -> void:
	var hero := story_world.world.hero
	if visible or hero.state == Hero.State.DEAD or get_tree().paused or Game.hero_held:
		return
	Game.close_modals(self)
	visible = true
	set_process(true)
	Game.register_mouse_blocker(GROUP, true)
	hot = -1
	_t = 0.0
	refresh()


func close() -> void:
	if visible:
		visible = false
		set_process(false)
		Game.register_mouse_blocker(GROUP, false)


## Where a place on the island lies on the screen.
static func spot(p: Vector3) -> Vector2:
	return MAP.position + IslandMap.at(p) * MAP.size


func refresh() -> void:
	marks.clear()
	for e in IslandMap.errands(story_world.stands):
		var lines := []
		for row: Array in e.rows:
			lines.append([row[1], row[2]])
		marks.append({"kind": "errand", "at": spot(e.at), "mark": e.mark, "tracked": e.tracked, "lines": lines,
				"id": e.rows.map(func(r: Array) -> String: return r[0])})
	for l in IslandMap.lanterns():
		marks.append({"kind": "lantern", "at": spot(l.at), "mark": l.mark, "tracked": false, "lines": [[l.title, ""]], "id": l.id})
	_part()
	page.queue_redraw()


## A lantern steps aside for an errand on the same spot, so both can be read and clicked.
func _part() -> void:
	for l in marks:
		if l.kind != "lantern":
			continue
		for e in marks:
			if e.kind == "errand" and (e.at as Vector2).distance_to(l.at) < 34.0:
				l.at = e.at + Vector2(34, -10)


func _process(delta: float) -> void:
	_t += delta
	if fposmod(_t, 0.25) < delta:
		refresh()
	_over.queue_redraw()


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"world_map"):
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


static func close_rect() -> Rect2:
	return Rect2(MAP.end.x - 176, MAP.end.y - 66, 156, 46)


func _mark_at(p: Vector2) -> int:
	var best := -1
	var near := REACH
	for i in marks.size():
		var d := p.distance_to(marks[i].at)
		if d < near:
			near = d
			best = i
	return best


func _on_gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var now := _mark_at(mouse.position)
	if now != hot:
		hot = now
	var press := event as InputEventMouseButton
	if press and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		if close_rect().has_point(press.position):
			close()
		elif hot >= 0:
			click(hot)
	page.accept_event()


func click(i: int) -> void:
	var m := marks[i]
	if m.kind == "lantern":
		if story_world.follow_light(m.id):
			close()
		return
	var under_way: Array = m.id.filter(func(k: String) -> bool: return Game.story.is_active(k))
	if not under_way.is_empty():  # another click takes the next one there
		Game.story.track(under_way[(under_way.find(Game.story.tracked) + 1) % under_way.size()])
		refresh()


## What a click would do, in words.
func _hint(m: Dictionary) -> String:
	if m.kind == "lantern":
		var why := story_world.why_no_light(m.id)
		return why if why != "" else "Click to follow the light here"
	if not m.id.any(func(k: String) -> bool: return Game.story.is_active(k)):
		return ""
	return "Followed" if m.tracked and m.id.size() == 1 else "Click to follow this quest"


func _draw_page() -> void:
	page.draw_rect(Rect2(Vector2.ZERO, page.size), Color(HudKit.DARK, 0.45))
	HudKit.frame(page, &"panel", FRAME, 40.0)
	page.draw_texture_rect(IslandMap.ART, MAP, false)
	page.draw_rect(MAP, HudKit.DARK, false, 3.0)
	HudKit.frame(page, &"strap", close_rect(), 13.0)
	var words := HudKit.Words.new()
	words.add("The Dusk Coast", MAP.position + Vector2(30, 40), 36, HudKit.GOLD, 0, true, 8)
	for row: Array in NAMES:
		words.add(row[0], spot(Vector3(row[1].x, 0, row[1].y)), 22, HudKit.PAPER, 1, true, 7)
	words.add("Close", close_rect().get_center(), 21, HudKit.PAPER, 1, true)
	_draw_legend(words)
	words.draw(page)


func _draw_legend(words: HudKit.Words) -> void:
	var rows := [[IslandMap.Mark.HERO, "You"], [IslandMap.Mark.NEW, "A new quest"], [IslandMap.Mark.GOAL, "The followed quest"],
			[IslandMap.Mark.READY, "Ready to hand in"], [IslandMap.Mark.OTHER_GOAL, "Another quest"], [IslandMap.Mark.LIT, "A burning lantern"],
			[IslandMap.Mark.DARK, "A dark lantern"]]
	for i in rows.size():
		var p := LEGEND.position + Vector2(i / 4 * 224, i % 4 * 38)
		IslandMap.draw(page, rows[i][0], p, 30.0)
		words.add(rows[i][1], p + Vector2(24, 0), 19, HudKit.PAPER, 0, true, 6)


func _draw_over() -> void:
	var hero := story_world.world.hero
	for i in marks.size():
		var m := marks[i]
		var size := (40.0 if m.kind == "lantern" else 38.0) * (1.18 if i == hot else 1.0)
		if m.tracked:
			var beat := fposmod(_t, 1.6) / 1.6
			IslandMap.draw(_over, IslandMap.Mark.RING, m.at, 26.0 + 40.0 * beat, 0.0, Color(1, 1, 1, 1.0 - beat))
		IslandMap.draw(_over, m.mark, m.at, size)
	IslandMap.draw(_over, IslandMap.Mark.HERO, spot(hero.global_position), 40.0, IslandMap.bearing(hero.forward()))
	if hot >= 0 and hot < marks.size():
		_draw_tip(marks[hot])


func _draw_tip(m: Dictionary) -> void:
	var rows := []  # [line, size, color, heavy]
	for l: Array in m.lines:
		rows.append([l[0], 21, HudKit.GOLD, true])
		for line in HudKit.wrap(l[1], 18, 360.0):
			if line != "":
				rows.append([line, 18, HudKit.PAPER, false])
	var hint := _hint(m)
	if hint != "":
		rows.append([hint, 17, HudKit.JADE, false])
	var wide := 0.0
	var tall := 24.0
	for r: Array in rows:
		wide = maxf(wide, HudKit.width(r[0], r[1], r[3]))
		tall += r[1] + 8.0
	var box := Rect2(m.at + Vector2(30, -tall * 0.5), Vector2(wide + 44.0, tall))
	if box.end.x > MAP.end.x - 10.0:
		box.position.x = m.at.x - 30.0 - box.size.x
	box.position.y = clampf(box.position.y, MAP.position.y + 10.0, MAP.end.y - 10.0 - tall)
	HudKit.frame(_over, &"strap", box, 13.0)
	var words := HudKit.Words.new()
	var y := box.position.y + 12.0
	for r: Array in rows:
		words.add(r[0], Vector2(box.position.x + 22.0, y + (r[1] + 8.0) * 0.5), r[1], r[2], 0, r[3])
		y += r[1] + 8.0
	words.draw(_over)
