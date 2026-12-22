class_name SkillBar
extends Control
## The skill bar at the bottom of the screen: one icon tile per skill of the Guardian or the
## Duelist, its key under it, a sweep and the seconds while it cools down. The Wanderer has no
## icons, so no bar. A tile redraws only when what it shows changes.

## Astra pack 37, by the ids Hero.skill_cd_left takes.
const ICONS := {
	&"thrust": preload("res://assets/ui/skills/thrust.png"),
	&"guard": preload("res://assets/ui/skills/guard.png"),
	&"step_back": preload("res://assets/ui/skills/step_back.png"),
	&"shield_bash": preload("res://assets/ui/skills/shield_bash.png"),
	&"shieldquake": preload("res://assets/ui/skills/shieldquake.png"),
	&"breakthrough": preload("res://assets/ui/skills/breakthrough.png"),
	&"guardians_roar": preload("res://assets/ui/skills/guardians_roar.png"),
	&"blade_combo": preload("res://assets/ui/skills/blade_combo.png"),
	&"dash": preload("res://assets/ui/skills/dash.png"),
	&"leaping_slash": preload("res://assets/ui/skills/leaping_slash.png"),
	&"crystal_flurry": preload("res://assets/ui/skills/crystal_flurry.png"),
	&"passing_cut": preload("res://assets/ui/skills/passing_cut.png"),
	&"blade_spiral": preload("res://assets/ui/skills/blade_spiral.png"),
	&"quickening": preload("res://assets/ui/skills/quickening.png"),
}

## [skill, input action] in bar order; an empty entry is a wider gap between groups.
const GUARDIAN := [[&"thrust", &"attack"], [&"guard", &"block"], [&"step_back", &"step_back"], [],
		[&"shieldquake", &"crescent"], [&"breakthrough", &"counter"], [&"guardians_roar", &"skill_r"],
		[&"shield_bash", &"class_skill"], [], [&"quickening", &"speed_burst"]]
const DUELIST := [[&"blade_combo", &"attack"], [&"dash", &"roll"], [],
		[&"crystal_flurry", &"crescent"], [&"passing_cut", &"counter"], [&"blade_spiral", &"skill_r"],
		[&"leaping_slash", &"class_skill"], [], [&"quickening", &"speed_burst"]]

const TILE := 72.0
const GAP := 10.0
const GROUP_GAP := 18.0
const TOP := 944.0  ## the tiles' top edge on the 1080p canvas; keycaps hang under them

var slots: Array[Slot] = []
var _role := -1
var _mp: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_mp = Label.new()
	_mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mp.add_theme_font_size_override("font_size", 19)
	_mp.add_theme_color_override("font_color", Hero.ICE)
	_mp.add_theme_color_override("font_outline_color", Color("241c31"))
	_mp.add_theme_constant_override("outline_size", 6)
	_mp.size = Vector2(120, 26)
	_mp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_mp)


func slot(id: StringName) -> Slot:
	for s in slots:
		if s.id == id:
			return s
	return null


func tick(hero: Hero) -> void:
	if hero.role != _role:
		_rebuild(hero.role)
	for s in slots:
		s.refresh(hero)
	var spiral := slot(&"blade_spiral")
	_mp.visible = spiral != null
	if spiral:
		_mp.position = spiral.position + Vector2(TILE * 0.5 - _mp.size.x * 0.5, -28)
		var text := "MP %d" % roundi(hero.reserve.mp)
		if _mp.text != text:
			_mp.text = text


func _rebuild(role: int) -> void:
	_role = role
	for s in slots:
		remove_child(s)
		s.queue_free()
	slots.clear()
	var layout: Array = GUARDIAN if role == Hero.Role.LANCER else (DUELIST if role == Hero.Role.SWORDSMAN else [])
	var width := 0.0
	for entry: Array in layout:
		width += GROUP_GAP - GAP if entry.is_empty() else TILE + GAP
	var x := roundf(960.0 - (width - GAP) * 0.5)
	var accent := Color("ffd65a") if role == Hero.Role.LANCER else Color("9fe8ff")
	for entry: Array in layout:
		if entry.is_empty():
			x += GROUP_GAP - GAP
			continue
		var s := Slot.new()
		s.id = entry[0]
		s.action = entry[1]
		s.icon = ICONS[s.id]
		s.accent = accent
		s.position = Vector2(x, TOP)
		s.size = Vector2(TILE, TILE)
		add_child(s)
		slots.append(s)
		x += TILE + GAP


## The darkness over the part of a square tile still to wait: clockwise from the top, the part
## already served is clear.
static func draw_sweep(on: CanvasItem, r: Rect2, left: float, color: Color) -> void:
	if left <= 0.005:
		return
	if left >= 0.995:
		on.draw_rect(r, color)
		return
	var c := r.get_center()
	var half := r.size * 0.5
	var from := TAU * (1.0 - left)
	var points := PackedVector2Array([c, c + _edge(from, half)])
	for corner: float in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		if corner > from + 0.01:
			points.append(c + _edge(corner, half))
	points.append(c + Vector2(0, -half.y))
	on.draw_colored_polygon(points, color)


## Where a ray at `angle` (0 = up, clockwise) leaves a square of half size `half`.
static func _edge(angle: float, half: Vector2) -> Vector2:
	var d := Vector2(sin(angle), -cos(angle))
	return d * minf(half.x / maxf(absf(d.x), 0.0001), half.y / maxf(absf(d.y), 0.0001))


static func seconds_text(left: float) -> String:
	return "%.1f" % (ceilf(left * 10.0) * 0.1) if left < 9.95 else str(ceili(left))


static func draw_keycap(on: CanvasItem, centre: Vector2, text: String, alpha: float, box: StyleBoxFlat) -> void:
	var font := ThemeDB.fallback_font
	var w := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0, 24.0)
	var r := Rect2(centre - Vector2(w * 0.5, 10.0), Vector2(w, 20.0))
	box.draw(on.get_canvas_item(), r)
	on.draw_string(font, Vector2(r.position.x, r.position.y + 15.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, 15,
			Color(1, 0.96, 0.9, alpha))


static func box(fill: Color, radius: int, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(width)
	return sb


## One tile.
class Slot extends Control:
	var id: StringName
	var action: StringName
	var icon: Texture2D
	var accent := Color.WHITE
	## What is drawn now; the tests read these.
	var cd_left := 0.0
	var usable := true
	var built := true  ## Quickening has its icon but no skill yet
	var ready_now := false  ## Shield Bash: a block can be answered this moment
	var charges := -1  ## the Duelist's rolls, else -1
	var key_text := ""
	var _cd_total := 0.0
	var _frac := 0.0
	var _drawn := []
	var _frame := SkillBar.box(Color(0.12, 0.07, 0.14, 0.92), 8)
	var _cap := SkillBar.box(Color(0.12, 0.07, 0.14, 0.95), 5, Color(0.65, 0.58, 0.75), 1)
	var _glow := SkillBar.box(Color.TRANSPARENT, 8, Color.WHITE, 3)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE

	func refresh(hero: Hero) -> void:
		built = id != &"quickening"
		var left := hero.skill_cd_left(id)
		# the sweep is measured against what the cooldown was when it started
		if left > cd_left + 0.001 or _cd_total <= 0.0:
			_cd_total = left
		cd_left = left
		_frac = clampf(left / _cd_total, 0.0, 1.0) if _cd_total > 0.0 else 0.0
		usable = built and hero.skill_usable(id)
		ready_now = id == &"shield_bash" and hero.bash_ready()
		charges = hero.rolls if id == &"dash" else -1
		key_text = Controls.key_label(action)
		var state := [roundi(_frac * 90.0), ceili(cd_left * 10.0), usable, ready_now, charges, key_text]
		if state != _drawn:
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		_frame.draw(get_canvas_item(), r.grow(3))
		var tint := Color.WHITE
		if not built:
			tint = Color(0.35, 0.34, 0.4)
		elif cd_left > 0.0:
			tint = Color(0.85, 0.83, 0.9)
		elif not usable:
			tint = Color(0.45, 0.43, 0.52)
		draw_texture_rect(icon, r, false, tint)
		var font := ThemeDB.fallback_font
		if cd_left > 0.0:
			SkillBar.draw_sweep(self, r, _frac, Color(0.05, 0.03, 0.08, 0.56))
			var text := SkillBar.seconds_text(cd_left)
			var at := Vector2(0, size.y * 0.5 + 9.0)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, 8, Color(0.05, 0.02, 0.08))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color.WHITE)
		if not built:
			draw_string_outline(font, Vector2(0, size.y * 0.5 + 6.0), "SOON", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 6, Color(0.05, 0.02, 0.08))
			draw_string(font, Vector2(0, size.y * 0.5 + 6.0), "SOON", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.82, 0.8, 0.88))
		if ready_now:
			_glow.border_color = accent
			_glow.draw(get_canvas_item(), r.grow(3))
		if charges >= 0:
			draw_string_outline(font, Vector2(0, 19), str(charges), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6.0, 20, 7, Color(0.05, 0.02, 0.08))
			draw_string(font, Vector2(0, 19), str(charges), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6.0, 20, Color("74e9ff"))
		SkillBar.draw_keycap(self, Vector2(size.x * 0.5, size.y + 12.0), key_text, 1.0 if built else 0.5, _cap)
