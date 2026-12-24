class_name ShioriPiece
extends HudPiece
## Shiori's strap and, under it, what she says when she is off the screen. Never over the fighters (D213).

const ShioriScript := preload("res://scripts/actors/shiori_companion.gd")
const BarkScene := preload("res://polish/Bark.tscn")  ## Astra 33: Shiori's line off screen

var strap := Strap.new()
var line_panel: Panel
var line: Label


func _init() -> void:
	super(&"shiori", Vector2(48, 180))
	strap.size = Vector2(240, 66)
	strap.visible = false
	add_child(strap)
	line_panel = BarkScene.instantiate()
	line_panel.visible = false
	add_child(line_panel)
	line = line_panel.get_node("Line")
	line.add_theme_font_override("font", HudKit.body)
	var speaker: Label = line_panel.get_node("Speaker")
	speaker.text = "Shiori"
	speaker.add_theme_font_override("font", HudKit.bold)
	speaker.add_theme_color_override("font_color", HudKit.JADE)
	speaker.add_theme_font_size_override("font_size", 17)


## From `y` down; says where the strap ends.
func lay(y: float) -> float:
	strap.position = Vector2(48, y)
	line_panel.position = Vector2(48, y + strap.size.y + 8.0)
	return y + strap.size.y


func tick(shiori: Variant, stats_open: bool) -> void:
	_show_line(shiori, stats_open)
	if strap.visible:
		strap.set_state(float(shiori.cast_progress()) if bool(shiori.is_casting()) else -1.0, float(shiori.emergency_ready_frac()))


func _show_line(shiori: Variant, stats_open: bool) -> void:
	var left := 0.0 if shiori == null else float(shiori.bark_time_left())
	line_panel.visible = left > 0.0 and not stats_open
	if not line_panel.visible:
		return
	var said := String(shiori.last_bark)
	var width := minf(346.0, get_viewport().get_visible_rect().size.x - 96.0)
	if line.text != said or line_panel.size.x != width:
		line.text = said
		line.size.x = width - 26.0
		line_panel.size = Vector2(width, maxf(82.0, line.position.y + line.get_line_count() * line.get_line_height() + 8.0))
	line_panel.modulate.a = clampf(left / ShioriScript.BARK_FADE, 0.0, 1.0)


## Shiori: her cast while she casts, and how close her emergency mend is.
class Strap extends Control:
	var _cast := -1.0
	var _mend := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## cast: 0 to 1, or -1 when she isn't casting.
	func set_state(cast: float, mend: float) -> void:
		cast = snappedf(cast, 0.01)
		mend = floorf(clampf(mend, 0.0, 1.0) * 100.0) * 0.01
		if cast != _cast or mend != _mend:
			_cast = cast
			_mend = mend
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 11.0)
		var words := HudKit.Words.new()
		words.add("Shiori", Vector2(16, 20), 19, HudKit.JADE, 0, true)
		var ready := _mend >= 1.0
		words.add("Mend ready" if ready else "Mend %d%%" % roundi(_mend * 100.0), Vector2(size.x - 18, 20), 17,
				HudKit.JADE if ready else HudKit.MUTED, 2, true)
		if _cast >= 0.0:
			HudKit.bar(self, Rect2(17, 42, size.x - 35, 8), _cast, HudKit.HEAL)
		else:
			words.add("Companion", Vector2(16, 46), 17, HudKit.MUTED, 0, true)
		words.draw(self)
