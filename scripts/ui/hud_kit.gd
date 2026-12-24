class_name HudKit
extends RefCounted
## The look every HUD piece shares (Astra pack 38, D153): the palette, the Bitter font, the
## leather and bronze frames, keycaps and bars. The helpers draw on the CanvasItem they are given,
## from inside its _draw. Sizes are in the 1920 x 1080 canvas, which the window scales as a whole.
##
## Each change of texture is a draw call, so a piece with many parts draws its frames, then its
## icons and plates, and its lines last, collected in a Words.

const PAPER := Color("fff2d5")
const GOLD := Color("edc083")
const MUTED := Color("d0bfad")
const DIM := Color("92919b")
const DARK := Color("17141d")
const TRACK := Color("1a151e")
const STITCH := Color("916640")
const AQUA := Color("acddeb")
const ROSE := Color("ffab91")
const JADE := Color("acdcc4")

const HP := Color("c7423f")
const MP := Color("3681b5")
const GUARD := Color("849ca5")
const GUARD_BROKEN := Color("d47739")
const BOSS := Color("ac3540")
const ENEMY := Color("cd5042")
const QUICK := Color("7cc2ff")  ## Quickening's text: a step lighter than Hero.QUICK_BLUE, which its bars and edges use
const HEAL := Color("6fc6aa")
const EXP := Color("bf8841")
const TRAIL := Color("e5b681")  ## what a bar just lost

const FONT := preload("res://assets/ui/hud38/Bitter.ttf")
const PORTRAIT := preload("res://assets/ui/hud38/portrait.png")
const BELL := preload("res://assets/ui/hud38/bell.png")
const GEM := preload("res://assets/ui/hud38/gem.png")
const COIN := preload("res://assets/ui/hud38/coin.png")
const LOCK := preload("res://assets/ui/hud38/lock.png")
## Every skill icon (packs 37 and 38) on one sheet of 256 px cells, eight to a row, in this order;
## the same again in grey two rows down.
const ICONS := preload("res://assets/ui/hud38/icons.png")
const ICON_ORDER: Array[StringName] = [&"thrust", &"guard", &"step_back", &"shield_bash", &"shieldquake",
		&"breakthrough", &"guardians_roar", &"blade_combo", &"dash", &"leaping_slash", &"crystal_flurry",
		&"passing_cut", &"blade_spiral", &"quickening", &"fist_combo", &"wanderer_roll"]
## Frame name -> [texture, nine-slice margin in the texture].
const FRAMES := {
	&"panel": [preload("res://assets/ui/hud38/panel.png"), 60.0],
	&"strap": [preload("res://assets/ui/hud38/strap.png"), 60.0],
	&"well": [preload("res://assets/ui/hud38/well.png"), 34.0],
}
const WEIGHT_AXIS := 2003265652  # "wght"
const MIN_TEXT := 15  ## shrunk text stops here, then loses letters: 10 px on a 720p screen

## What names, numbers and prompts are written with.
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 +-×!?.,:'%/()"
const DIGITS := "0123456789+,./s"
## Text that first appears in a fight: [size, stroke, what is written in it], all heavy.
const FIGHT_TEXT := [[64, 12, DIGITS], [25, 8, "HITS" + DIGITS], [29, 8, DIGITS], [18, 8, DIGITS], [22, 7, DIGITS],
		[20, 6, LETTERS], [18, 6, LETTERS], [18, 5, LETTERS], [16, 5, LETTERS], [19, 0, LETTERS], [18, 0, LETTERS],
		[50, 10, LETTERS], [21, 6, LETTERS]]

static var body := _font(600.0)
static var bold := _font(790.0)
static var _boxes := {}


static func _font(weight: float) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = FONT
	f.variation_opentype = {WEIGHT_AXIS: weight}
	f.spacing_space = 3  # Bitter's own space closes up under an outline
	return f


## A nine-slice frame whose corners are `edge` wide on screen, whatever the texture's own margin.
static func frame(on: CanvasItem, id: StringName, r: Rect2, edge := 18.0) -> void:
	var sb: StyleBoxTexture = _boxes.get(id)
	if sb == null:
		sb = StyleBoxTexture.new()
		sb.texture = FRAMES[id][0]
		sb.set_texture_margin_all(FRAMES[id][1])
		_boxes[id] = sb
	var k := minf(edge, minf(r.size.x, r.size.y) * 0.49) / float(FRAMES[id][1])
	on.draw_set_transform(r.position, 0.0, Vector2.ONE * k)
	sb.draw(on.get_canvas_item(), Rect2(Vector2.ZERO, r.size / k))
	on.draw_set_transform(Vector2.ZERO)


## The leather panel as a StyleBox, for the windows built from containers. Its corners keep the
## texture's own size, so only a large window should use it.
static func panel_box(margin: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = FRAMES[&"panel"][0]
	sb.set_texture_margin_all(FRAMES[&"panel"][1])
	sb.set_content_margin_all(margin)
	return sb


static func icon(on: CanvasItem, id: StringName, r: Rect2, grey := false) -> void:
	var cell := ICON_ORDER.find(id)
	on.draw_texture_rect_region(ICONS, r, Rect2(cell % 8 * 256, (cell / 8 + (2 if grey else 0)) * 256, 256, 256),
			Color(0.74, 0.74, 0.78) if grey else Color.WHITE)


## Lines of text held back to be drawn together: all outlines, then all letters, sizes in turn.
class Words:
	var _lines := []  # [size, heavy, stroke, color, line, position]

	func add(line: String, at: Vector2, size: int, color := PAPER, align := 0, heavy := false, stroke := 0, limit := 0.0) -> void:
		var f: FontVariation = HudKit.bold if heavy else HudKit.body
		var wide := HudKit.width(line, size, heavy)
		if limit > 0.0 and wide > limit:
			size = maxi(MIN_TEXT, floori(size * limit / wide))
			wide = HudKit.width(line, size, heavy)
			while wide > limit and line.length() > 2:
				line = line.left(line.length() - 2) + "…"
				wide = HudKit.width(line, size, heavy)
		var p := Vector2(at.x - wide * align * 0.5, at.y + (f.get_ascent(size) - f.get_descent(size)) * 0.5).round()
		_lines.append([size, heavy, stroke, color, line, p])

	func draw(on: CanvasItem) -> void:
		_lines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] and not b[1])
		for l: Array in _lines:
			if l[2] > 0:
				on.draw_string_outline(HudKit.bold if l[1] else HudKit.body, l[5], l[4], HORIZONTAL_ALIGNMENT_LEFT, -1, l[0], l[2],
						Color(DARK, l[3].a))
		for l: Array in _lines:
			on.draw_string(HudKit.bold if l[1] else HudKit.body, l[5], l[4], HORIZONTAL_ALIGNMENT_LEFT, -1, l[0], l[3])


## One line of text, centred vertically on `at`. align: 0 starts there, 1 is centred, 2 ends there.
## Longer than `limit`, it shrinks and then loses letters.
static func text(on: CanvasItem, line: String, at: Vector2, size: int, color := PAPER, align := 0,
		heavy := false, stroke := 0, limit := 0.0) -> void:
	var words := Words.new()
	words.add(line, at, size, color, align, heavy, stroke, limit)
	words.draw(on)


## Paints the letters of FIGHT_TEXT once, off the screen, and goes. A letter in a new size or outline is
## drawn and sent to the graphics card the first time it is used: 3 to 6 ms on the frame of a hit.
class Warm extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(-9000, -9000)

	func _draw() -> void:
		for row: Array in FIGHT_TEXT:
			HudKit.text(self, row[2], Vector2.ZERO, row[0], PAPER, 0, true, row[1])
		get_tree().process_frame.connect(queue_free, CONNECT_ONE_SHOT)


## 1310 reads as "1,310".
static func number(n: int) -> String:
	var digits := str(absi(n))
	var i := digits.length() - 3
	while i > 0:
		digits = digits.insert(i, ",")
		i -= 3
	return "-" + digits if n < 0 else digits


static func width(line: String, size: int, heavy := false) -> float:
	return (bold if heavy else body).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A small dark plate with a stitched border. Given `words`, its line waits there.
static func tag(on: CanvasItem, centre: Vector2, wide: float, line: String, color := GOLD, size := 18, words: Words = null) -> void:
	var h := size + 10.0
	var r := Rect2((centre - Vector2(wide, h) * 0.5).round(), Vector2(wide, h))
	if color.a >= 1.0:  # filled rectangles draw together, an outline is a draw call of its own
		on.draw_rect(r.grow(0.75), STITCH)
		on.draw_rect(r.grow(-0.75), DARK)
	else:
		on.draw_rect(r, Color(DARK, color.a))
		on.draw_rect(r, Color(STITCH, color.a), false, 1.5)
	if words:
		words.add(line, r.get_center(), size, color, 1, true, 0, wide - 6.0)
	else:
		text(on, line, r.get_center(), size, color, 1, true, 0, wide - 6.0)


## A key's plate, no wider than `widest`.
static func keycap(on: CanvasItem, centre: Vector2, key: String, color := PAPER, size := 18, widest := INF, words: Words = null) -> void:
	tag(on, centre, minf(keycap_width(key, size), widest), key_caption(key), color, size, words)


static func keycap_width(key: String, size := 18) -> float:
	return maxf(width(key_caption(key), size, true) + 16.0, size * 1.9)


## Controls.key_label's "SPACE" reads as "Space"; short ones (Q, LMB, F3) stay as they are.
static func key_caption(key: String) -> String:
	return key.capitalize() if key.length() > 3 else key


## A bar's fill in its well: the part just lost trails behind in amber.
static func bar(on: CanvasItem, r: Rect2, value: float, color: Color, trail := 0.0, well := true) -> void:
	if well:
		frame(on, &"well", r.grow(4), 6.0)
	on.draw_rect(r, TRACK)
	if trail > value:
		on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(trail, 0.0, 1.0), r.size.y)), TRAIL)
	var n := r.size.x * clampf(value, 0.0, 1.0)
	if n < 0.5:
		return
	on.draw_rect(Rect2(r.position, Vector2(n, r.size.y)), color.darkened(0.22))
	on.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(n, r.size.y * 0.66)), color)
	on.draw_rect(Rect2(r.position, Vector2(n, minf(3.0, r.size.y * 0.3))), color.lightened(0.42))
	if n > 3.0 and value < 0.999 and r.size.y < 17.0:  # on a tall bar it would cross the numbers
		on.draw_rect(Rect2(r.position + Vector2(n - 2.0, 0), Vector2(2, r.size.y)), PAPER)


static func picture(on: CanvasItem, tex: Texture2D, centre: Vector2, size: float, tint := Color.WHITE) -> void:
	on.draw_texture_rect(tex, Rect2(centre - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)


## Text broken into lines no wider than `wide`.
static func wrap(line: String, size: int, wide: float, heavy := false) -> PackedStringArray:
	var out := PackedStringArray()
	for part in line.split("\n"):
		var row := ""
		for word in part.split(" ", false):
			var longer := word if row == "" else row + " " + word
			if row != "" and width(longer, size, heavy) > wide:
				out.append(row)
				row = word
			else:
				row = longer
		out.append(row)
	return out


## For the few pieces that are Labels.
static func label(font_size: int, color := PAPER, stroke := 6, heavy := true) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", bold if heavy else body)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", stroke)
	return l


## A leather button for the few places the mouse chooses. `line` can be changed through its text.
static func button(line: String, wide: float) -> Button:
	var b := Button.new()
	b.text = line
	b.size = Vector2(wide, 58)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color.TRANSPARENT)  # drawn below, over the leather
	b.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, b.size)
		var lit := b.is_hovered()
		frame(b, &"strap", r, 14.0)
		if lit:
			b.draw_rect(r.grow(-5), Color(GOLD, 0.24 if b.button_pressed else 0.13))
			b.draw_rect(r.grow(-1), GOLD, false, 2.0)
		text(b, b.text, r.get_center(), 24, GOLD if lit else PAPER, 1, true, 0, wide - 24.0))
	return b


## A slider from 0 to 1 in steps of 5%: a bar in its well, with the gem to drag.
static func slider(wide: float) -> HSlider:
	var s := HSlider.new()
	s.size = Vector2(wide, 40)
	s.max_value = 1.0
	s.step = 0.05
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	var none := ImageTexture.create_from_image(Image.create_empty(34, 34, false, Image.FORMAT_RGBA8))
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(part, none)  # drawn below; its width is the gem's room at each end
	s.draw.connect(func() -> void:
		var mid := s.size.y * 0.5
		bar(s, Rect2(17, mid - 7, s.size.x - 34, 14), s.value, GOLD)
		picture(s, GEM, Vector2(17 + (s.size.x - 34) * s.value, mid), 40.0))
	return s


## A band across the screen with a big title and the key that goes on.
static func title_card(on: Control, title: String, action: StringName, line: String) -> void:
	var c := Vector2(960, 500)
	on.draw_rect(Rect2(0, c.y - 130, on.size.x, 260), Color(DARK, 0.72))
	for y: float in [c.y - 130, c.y + 130]:
		on.draw_rect(Rect2(0, y - 1, on.size.x, 2), STITCH)
		picture(on, GEM, Vector2(c.x, y), 34.0)
	text(on, title, c - Vector2(0, 32), 84, PAPER, 1, true, 12)
	var key := Controls.key_label(action)
	var cap := keycap_width(key, 26)
	var x := c.x - (cap + 14.0 + width(line, 28)) * 0.5
	keycap(on, Vector2(x + cap * 0.5, c.y + 62), key, GOLD, 26)
	text(on, line, Vector2(x + cap + 14, c.y + 62), 28, PAPER)
