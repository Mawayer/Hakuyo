class_name TalkBox
extends CanvasLayer
## A talk: who speaks, their lines one at a time, and the player's answers. The lines are
## data/region1/dialogue.json's. The hero stands still; Esc leaves. It also asks for the player's name.

## Something a line or an answer does ("start:q1", "shop", "finish:q4"): StoryWorld does it.
signal acted(action: String)
signal closed(who: String)
signal named(name: String)

const GROUP := &"talk_box"
const WIDE := 1040.0
const TALL := 236.0
const ANSWERS := 1180.0  ## their left side
const TEXT := 25
const SPEED := 62.0  ## letters a second
const NAME_MAX := 14

var who := ""
var node := ""
var naming := false
var typed := ""
var choices: Array[Dictionary] = []  ## what can be answered now
var waiting := false  ## something plays before the talk goes on (Issei's lantern)
var _people: Dictionary = DataDB.table(&"region1/dialogue").people
var _speaker := ""
var _lines: Array[String] = []
var _at := 0
var _shown := 0.0
var _hot := 0
var _next := ""
var _page: Control
var _spots: Array[Rect2] = []
var _t := 0.0


func _ready() -> void:
	layer = 23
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
	if visible:
		Game.hero_held = false


## Opens at the first entry whose condition holds.
func open(id: String, speaker: String) -> bool:
	for e: Dictionary in _people[id].entry:
		if Game.story.holds(e["if"]):
			who = id
			_speaker = speaker
			Game.close_modals(self)
			visible = true
			waiting = false
			Game.hero_held = true
			Game.register_mouse_blocker(GROUP, true)
			get_parent().move_child.call_deferred(self, -1)  # last in the tree hears the keys first
			_go(e.to)
			return true
	return false


func close() -> void:
	if not visible:
		return
	visible = false
	naming = false
	waiting = false
	Game.hero_held = false
	Game.register_mouse_blocker(GROUP, false)
	closed.emit(who)


func _go(to: String) -> void:
	node = to
	_lines.assign((_people[who].nodes[node].lines as Array).map(func(l: String) -> String: return Game.story.fill(l)))
	choices.clear()
	for c: Dictionary in _people[who].nodes[node].get("choices", []):
		if Game.story.holds(c.get("if", "")):
			choices.append(c)
	_at = 0
	_start_line()


func _start_line() -> void:
	_shown = 0.0
	_hot = 0
	_page.queue_redraw()


## The line on screen, whole: for the tests.
func line() -> String:
	return _lines[_at] if _at < _lines.size() else ""


func can_answer() -> bool:
	return visible and not naming and not waiting and _at == _lines.size() - 1 and _is_out() and not choices.is_empty()


func _is_out() -> bool:
	return _shown >= line().length()


## The next line, or what comes after the last one.
func go_on() -> void:
	if naming or waiting or not visible:
		return
	if not _is_out():
		_shown = 9999.0
	elif _at < _lines.size() - 1:
		_at += 1
		_start_line()
		return
	elif choices.is_empty():
		_after(_people[who].nodes[node].get("do", ""), "")
	_page.queue_redraw()


func answer(i: int) -> void:
	if can_answer() and i >= 0 and i < choices.size():
		var c := choices[i]
		var first: String = _people[who].nodes[node].get("do", "")
		_after("|".join([first, c.get("do", "")].filter(func(s: String) -> bool: return s != "")), c.get("to", ""))


## Does what was said, then opens the next node or ends the talk. "x>node" goes to that node once x is over.
func _after(doing: String, to: String) -> void:
	_next = to
	if doing.contains(">"):
		_next = doing.get_slice(">", 1)
		doing = doing.get_slice(">", 0)
	if doing == "ask_name":
		naming = true
		typed = Game.story.hero_name
		_page.queue_redraw()
		return
	if _next == "":
		close()  # first, so that what follows (a shop, a memory) finds the hero free
	for action in doing.split("|", false):
		acted.emit(action)
	if _next != "" and not waiting:
		resume()


## Goes on after something that made it wait.
func resume() -> void:
	waiting = false
	if visible and _next != "":
		var to := _next
		_next = ""
		_go(to)


static func clean_name(text: String) -> String:
	var out := ""
	for ch in text:
		if ch.unicode_at(0) >= 32 and ch not in "{}|<>\\/\"" and not (ch == " " and (out == "" or out.ends_with(" "))):
			out += ch
	return out.left(NAME_MAX)


func enter_name() -> bool:
	typed = clean_name(typed).strip_edges()
	if typed == "":
		return false
	naming = false
	Game.story.hero_name = typed
	named.emit(typed)
	resume()
	return true


# ---------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or key == null or get_tree().paused:
		return
	get_viewport().set_input_as_handled()  # no other key means anything during a talk
	if not key.pressed:
		return
	var code := key.physical_keycode
	if naming:
		if code == KEY_BACKSPACE:
			typed = typed.left(typed.length() - 1)
		elif code in [KEY_ENTER, KEY_KP_ENTER] and not key.echo:
			enter_name()
		elif code == KEY_ESCAPE:
			close()
		elif key.unicode >= 32:
			typed = clean_name(typed + char(key.unicode))
		_page.queue_redraw()
		return
	if key.echo:
		return
	if event.is_action_pressed(&"pause"):
		close()
	elif code >= KEY_1 and code <= KEY_9:
		answer(code - KEY_1)
	elif can_answer() and (event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down")):
		_hot = posmod(_hot + (-1 if event.is_action_pressed(&"move_up") else 1), choices.size())
		_page.queue_redraw()
	elif event.is_action_pressed(&"interact") or code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if can_answer():
			answer(_hot)
		else:
			go_on()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		for i in _spots.size():
			if _spots[i].has_point(event.position) and _hot != i:
				_hot = i
				_page.queue_redraw()
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:  # on release: a press would reach the hero
		if not can_answer():
			go_on()
			return
		for i in _spots.size():
			if _spots[i].has_point(click.position):
				answer(i)
				return


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if not _is_out() or naming:
		_shown += delta * SPEED
		_page.queue_redraw()


# ---------------------------------------------------------------- drawing
func _draw_page() -> void:
	var told := line().begins_with("*")
	var box := Rect2((1920.0 - WIDE) * 0.5, 1080.0 - TALL - 54.0, WIDE, TALL)
	HudKit.frame(_page, &"panel", box, 30.0)
	_page.draw_rect(box.grow(-16.0), Color("1f1a2299"))
	var words := HudKit.Words.new()
	var left := box.position.x + 52.0
	words.add(_speaker, Vector2(left, box.position.y + 44.0), 28, HudKit.GOLD, 0, true, 6)
	_page.draw_rect(Rect2(left, box.position.y + 68.0, WIDE - 104.0, 1.5), HudKit.STITCH)
	if naming:
		words.add("Your name", Vector2(left, box.position.y + 104.0), 21, HudKit.MUTED)
		var well := Rect2(left, box.position.y + 122.0, 520.0, 52.0)
		HudKit.frame(_page, &"well", well, 8.0)
		_page.draw_rect(well.grow(-5.0), HudKit.TRACK)
		words.add(typed + ("|" if fmod(_t, 1.0) < 0.55 else ""), Vector2(well.position.x + 18.0, well.get_center().y), 28, HudKit.PAPER, 0, true, 0, 484.0)
		HudKit.keycap(_page, Vector2(well.end.x + 54.0, well.get_center().y), "Enter", HudKit.GOLD, 18, INF, words)
		words.add("Write it in the book", Vector2(well.end.x + 104.0, well.get_center().y), 20, HudKit.PAPER)
		words.draw(_page)
		return
	var text := line().trim_prefix("*").trim_suffix("*")
	var left_over := int(_shown)
	var y := box.position.y + 100.0
	for row in HudKit.wrap(text, TEXT, WIDE - 104.0):
		if left_over <= 0:
			break
		words.add(row.left(left_over), Vector2(left, y), TEXT, HudKit.MUTED if told else HudKit.PAPER)
		left_over -= row.length()
		y += 34.0
	if can_answer():
		_draw_answers(box, words)
	elif _is_out() and not waiting:
		HudKit.keycap(_page, Vector2(box.end.x - 60.0, box.end.y - 34.0), Controls.key_label(&"interact"), HudKit.GOLD, 18, INF, words)
	words.draw(_page)


## The answers stand above the box on the right, clear of the two who talk (TalkShot.RIGHT).
func _draw_answers(box: Rect2, words: HudKit.Words) -> void:
	_spots.clear()
	var rows: Array[PackedStringArray] = []
	var tall := 0.0
	for c in choices:
		var said: String = c.say
		rows.append(HudKit.wrap(said.trim_prefix("*").trim_suffix("*"), 22, 590.0))
		tall += rows[-1].size() * 28.0 + 24.0 + 8.0
	var y := box.position.y - tall - 6.0
	for i in choices.size():
		var r := Rect2(ANSWERS, y, 700.0, rows[i].size() * 28.0 + 24.0)
		_spots.append(r)
		HudKit.frame(_page, &"strap", r, 14.0)
		if i == _hot:
			_page.draw_rect(r.grow(-5.0), Color(HudKit.GOLD, 0.18))
			_page.draw_rect(r.grow(-1.0), HudKit.GOLD, false, 2.0)
		HudKit.keycap(_page, Vector2(r.position.x + 38.0, r.get_center().y), str(i + 1), HudKit.GOLD if i == _hot else HudKit.MUTED, 18, INF, words)
		for k in rows[i].size():
			words.add(rows[i][k], Vector2(r.position.x + 74.0, r.position.y + 26.0 + k * 28.0), 22, HudKit.PAPER if i == _hot else HudKit.MUTED, 0, i == _hot)
		y += r.size.y + 8.0
