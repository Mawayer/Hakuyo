class_name StoryCards
extends CanvasLayer
## Full-screen moments: the opening's cards, a paper to read, the letter, a title. And, without
## stopping the game, a line of someone who isn't there (say).

signal finished

const GROUP := &"story_cards"
const WHITE := Color("ffffff")
const SAY_TIME := 3.2

## Tests: every card is over at once.
var instant := false
var seen: Array[String] = []  ## what was shown and said, for the tests
var _page: Control
var _voice: Control
var _cards: Array = []
var _at := 0
var _t := 0.0
var _said: Array = []  ## [speaker, text, color, seconds], waiting their turn
var _said_t := 0.0


func _ready() -> void:
	layer = 26
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_page.draw.connect(_draw_card)
	_page.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			_forward())
	add_child(_page)
	visible = false
	var over := CanvasLayer.new()
	over.layer = 21
	add_child(over)
	_voice = Control.new()
	_voice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voice.draw.connect(_draw_voice)
	over.add_child(_voice)


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


## Shows cards one after another; await it. A card is {"text", "look", "hold"}: look is "black" (white words on
## black), "paper" (handwriting on a slip), "letter" (paper, its letters coming one by one), "title" or "white"
## (no speaker, over the world). hold is how long it stays by itself, 0 until a key is pressed.
func play(cards: Array) -> void:
	for c: Dictionary in cards:
		seen.append(c.text)
	if instant or cards.is_empty():
		return
	Game.close_modals(self)
	_cards = cards
	_at = 0
	_t = 0.0
	visible = true
	Game.hero_held = true
	Game.register_mouse_blocker(GROUP, true)
	_page.queue_redraw()
	await finished
	Game.hero_held = false


## Any other window that opens would cover it, so it doesn't let itself be closed that way.
func close() -> void:
	pass


func is_playing() -> bool:
	return visible


func _forward() -> void:
	if not visible or _t < 0.25:
		return
	if _t < _out_at() and _cards[_at].get("look") != "title":
		_t = _out_at()
		return
	_at += 1
	_t = 0.0
	if _at >= _cards.size():
		_end()
	_page.queue_redraw()


func _end() -> void:
	visible = false
	Game.register_mouse_blocker(GROUP, false)
	finished.emit()


## When the card's words are all there.
func _out_at() -> float:
	var c: Dictionary = _cards[_at]
	return String(c.text).length() / 30.0 if c.get("look") == "letter" else 0.7


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or key == null or get_tree().paused:
		return
	get_viewport().set_input_as_handled()
	if key.pressed and not key.echo:
		if key.physical_keycode == KEY_ESCAPE and _cards[0].get("skip", false):
			_end()
		elif event.is_action_pressed(&"interact") or key.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_forward()


## A line in the lower middle that doesn't stop the game. speaker "" has the lost-word blank for a name.
func say(speaker: String, text: String, color := HudKit.JADE, seconds := SAY_TIME) -> void:
	seen.append(text)
	if _said.any(func(s: Array) -> bool: return s[1] == text):
		return
	_said.append([speaker if speaker != "" else "— — —", text, color, seconds])


## Forgets what is still waiting to be said: the moment has passed.
func hush() -> void:
	_said.clear()
	_said_t = 0.0
	_voice.queue_redraw()


func is_saying() -> bool:
	return not _said.is_empty()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_page.queue_redraw()
		var hold := float(_cards[_at].get("hold", 0.0))
		if hold > 0.0 and _t > hold:
			_t = maxf(_t, _out_at())
			_forward()
	if not _said.is_empty() and not visible:
		_said_t += delta
		if _said_t > _said[0][3]:
			_said.pop_front()
			_said_t = 0.0
		_voice.queue_redraw()


func _draw_voice() -> void:
	if _said.is_empty() or visible:
		return
	var s: Array = _said[0]
	var a := clampf(minf(_said_t / 0.25, (float(s[3]) - _said_t) / 0.4), 0.0, 1.0)
	var wide := maxf(HudKit.width(s[1], 26), HudKit.width(s[0], 19, true)) + 90.0
	_voice.draw_rect(Rect2(960.0 - wide * 0.5, 742.0, wide, 82.0), Color(HudKit.DARK, 0.62 * a))
	HudKit.text(_voice, s[0], Vector2(960, 764), 19, Color(s[2], a), 1, true, 5)
	HudKit.text(_voice, s[1], Vector2(960, 796), 26, Color(HudKit.PAPER if s[2] != WHITE else WHITE, a), 1, false, 6)


func _draw_card() -> void:
	if _cards.is_empty() or _at >= _cards.size():
		return
	var c: Dictionary = _cards[_at]
	var look: String = c.get("look", "black")
	var full := Rect2(0, 0, _page.size.x, _page.size.y)
	var a := clampf(_t / 0.7, 0.0, 1.0)
	var mid := Vector2(960, 520)
	match look:
		"title":
			_page.draw_rect(full, Color(HudKit.DARK, 0.35 * a))
			for y: float in [-92.0, 92.0]:
				_page.draw_rect(Rect2(560, mid.y + y, 800, 2), Color(HudKit.STITCH, a))
				HudKit.picture(_page, HudKit.GEM, mid + Vector2(0, y), 34.0, Color(1, 1, 1, a))
			HudKit.text(_page, c.text, mid - Vector2(0, 14), 78, Color(HudKit.PAPER, a), 1, true, 12)
			HudKit.text(_page, c.get("under", ""), mid + Vector2(0, 52), 25, Color(HudKit.GOLD, a), 1, false, 7)
		"white":
			_page.draw_rect(full, Color(HudKit.DARK, 0.3 * a))
			HudKit.text(_page, "— — —", mid - Vector2(0, 46), 26, Color(WHITE, a), 1, true, 6)
			HudKit.text(_page, c.text, mid + Vector2(0, 8), 54, Color(WHITE, a), 1, false, 8)
		"paper", "letter":
			_page.draw_rect(full, Color(HudKit.DARK, 0.72))
			var rows := HudKit.wrap(c.text, 30, 760.0)
			var tall := rows.size() * 46.0 + 120.0
			var sheet := Rect2(960 - 450, mid.y - tall * 0.5, 900, tall)
			_page.draw_rect(sheet.grow(3.0), Color("7a5a3c"))
			_page.draw_rect(sheet, Color("ead8b4"))
			for i in rows.size():  # faint ruled lines, as in Haru's book
				_page.draw_rect(Rect2(sheet.position.x + 50, sheet.position.y + 80 + i * 46.0, 800, 1), Color("b2946a66"))
			var out := int(_t * 30.0) if look == "letter" else 99999
			for i in rows.size():
				if out <= 0:
					break
				HudKit.text(_page, rows[i].left(out), sheet.position + Vector2(70, 62 + i * 46.0), 30, Color("4a3324"))
				out -= rows[i].length()
		_:
			_page.draw_rect(full, Color("08070c"))
			var rows := HudKit.wrap(c.text, 36, 1180.0)
			for i in rows.size():
				HudKit.text(_page, rows[i], mid + Vector2(0, (i - (rows.size() - 1) * 0.5) * 54.0), 36, Color(HudKit.PAPER, a), 1)
	if _t > _out_at() + 0.5 and float(c.get("hold", 0.0)) <= 0.0:
		HudKit.keycap(_page, Vector2(960, 968), Controls.key_label(&"interact"), Color(HudKit.GOLD, clampf(_t - _out_at() - 0.5, 0.0, 1.0)), 20)
		if _cards[0].get("skip", false):
			HudKit.text(_page, "Esc skips", Vector2(960, 1006), 17, HudKit.DIM, 1)
