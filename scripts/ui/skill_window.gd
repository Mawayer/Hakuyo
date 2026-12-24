class_name SkillWindow
extends CanvasLayer
## The skill window (K): every skill of the current class with its key, cooldown and, while it is
## locked, a padlock and what opens it. A plain list, no tree. The game runs on behind it: the hero
## can walk, and evade if that is on a key, but the mouse and the skill keys wait. K, Esc or its
## button closes it.

const GROUP := &"skill_window"
const SCRIM := Color("0c0d1ac9")
const FADE := 0.14
## Keys that open or change something the window would cover: it closes and lets them through.
const CLOSED_BY := [KEY_F1, KEY_F3, KEY_B, KEY_N]

var page: Page
var _scrim: ColorRect
var _open := 0.0
var _hero: Hero
var _closing := false  # the button is held down on Close


func _ready() -> void:
	layer = 24
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	_scrim = ColorRect.new()
	_scrim.color = SCRIM
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	# takes clicks and the wheel, so neither reaches the game behind it (a wheel tick would pass
	# through to the camera by default)
	_scrim.mouse_force_pass_scroll_events = false
	_scrim.gui_input.connect(_on_gui_input)
	add_child(_scrim)
	page = Page.new()
	_scrim.add_child(page)
	visible = false


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	_hero = get_tree().get_first_node_in_group("hero") as Hero
	if visible or _hero == null or _hero.state == Hero.State.DEAD or get_tree().paused:
		return
	var keys := get_tree().get_first_node_in_group("controls_panel")
	if keys:
		keys.visible = false
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	if spawner and spawner.visible:
		spawner.toggle()
	Game.close_modals(self)
	visible = true
	_closing = false
	_open = 0.0
	_scrim.modulate.a = 0.0
	Game.register_mouse_blocker(GROUP, true)
	page.refresh(_hero)


func close() -> void:
	if not visible:
		return
	visible = false
	Game.register_mouse_blocker(GROUP, false)


# before Game's own Esc, which would pause
func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"skill_window"):
		if get_tree().paused:
			return
		toggle()
	elif visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
	elif visible and event is InputEventKey and event.pressed \
			and ((event as InputEventKey).physical_keycode in CLOSED_BY or event.is_action_pressed(&"camera_toggle")):
		close()
		return  # the key goes on and does its own thing, with nothing under the window
	else:
		return
	get_viewport().set_input_as_handled()


func _on_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var id := page.skill_at(click.position)
		if id != &"":
			point(id, click.button_index == MOUSE_BUTTON_LEFT)
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	var on_close := page.close_rect.has_point(click.position)
	# on release: closing on the press would hand that same press to the hero as an attack
	if click.pressed:
		_closing = on_close
	elif _closing and on_close:
		close()


## Puts a skill point into a skill, or takes one back out, which has to wait for the end of a fight.
func point(id: StringName, add: bool) -> bool:
	if not Game.is_skill_unlocked(id, _hero.role) or (not add and _hero.in_combat()):
		return false
	var p := Game.progress()
	if not (p.strengthen(id, _hero.role) if add else p.weaken(id)):
		return false
	_hero.refresh_guard_max()
	page.refresh(_hero)
	Game.save_wanted.emit()
	return true


func _process(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(_hero) or _hero.state == Hero.State.DEAD:
		close()
		return
	_open = minf(_open + delta / FADE, 1.0)
	var eased := 1.0 - pow(1.0 - _open, 3.0)
	_scrim.modulate.a = eased
	page.position.y = roundf((1.0 - eased) * 14.0)
	page.hover(_scrim.get_local_mouse_position())
	page.refresh(_hero)


## The panel itself. It redraws only when something on it changes, and draws like the rest of the
## HUD: frames, then icons, then plates, then text.
class Page extends Control:
	const WIDE := 1130.0
	const HEAD := 128.0
	const ROW := 91.0
	const FOOT := 88.0
	const BOTTOM := 34.0
	const INSET := 52.0
	const ICON := 70.0
	const TEXT_X := 115.0  ## from the rows' left edge
	const PIP := 17.0  ## from one skill point to the next
	const GLYPH_BAY := 120.0  ## kept free between text and numbers: SkillCatalog.GLYPH_SLOTS go here
	const META := 200.0
	const CAP := 84.0
	const ROLES := ["", "Wanderer", "Guardian", "Duelist"]

	## What is shown, for the tests: {id, key, locked, meta, note, points, grown, rect}.
	var rows: Array[Dictionary] = []
	var points := 0  ## not spent yet
	var frame := Rect2()
	var close_rect := Rect2()
	var _role := 0
	var _line := 1.0
	var _close_key := ""
	var _hot := -1  # the row under the mouse; -2 is the close button
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func refresh(hero: Hero) -> void:
		var ids := SkillCatalog.skills_for_role(hero.role)
		ids.append(&"quickening")
		var tall := HEAD + ROW * (ids.size() - 1) + FOOT + BOTTOM
		frame = Rect2((Vector2(1920, 1080) - Vector2(WIDE, tall)) * 0.5, Vector2(WIDE, tall)).abs()
		frame.position = frame.position.round()
		close_rect = Rect2(frame.end.x - INSET - 176.0, frame.position.y + 38.0, 176.0, 52.0)
		_role = hero.role
		_close_key = HudKit.key_caption(Controls.key_label(&"skill_window"))
		rows.clear()
		points = Game.progress().points_left(hero.role)
		var y := frame.position.y + HEAD
		for id in ids:
			var locked := not Game.is_skill_unlocked(id, hero.role)
			var foot := id == &"quickening"
			var meta := SkillCatalog.format_meta(id, hero.flow)
			if locked:
				meta = ["Locked", SkillCatalog.unlock_text(id)]
			rows.append({"id": id, "locked": locked, "key": Controls.key_label(SkillCatalog.action(id)), "meta": meta[0], "note": meta[1],
					"points": Game.progress().rank(id) if SkillCatalog.can_grow(id) else -1, "grown": SkillCatalog.growth_text(id, Game.progress().rank(id)) if SkillCatalog.can_grow(id) else "",
					"rect": Rect2(frame.position.x + INSET, y, WIDE - INSET * 2.0, FOOT if foot else ROW)})
			y += ROW
		# a line is at least one pixel of the real screen, or some would vanish below 1080p
		var screen := Vector2(get_window().size) / Vector2(1920, 1080)
		_line = maxf(1.0, 1.0 / maxf(minf(screen.x, screen.y), 0.1))
		var state := [points, _role, _close_key, _hot, _line, rows.map(func(r: Dictionary) -> String: return str(r))]
		if state != _drawn:
			_drawn = state
			queue_redraw()

	func hover(at: Vector2) -> void:
		_hot = -2 if close_rect.has_point(at) else -1
		for i in rows.size():
			if (rows[i].rect as Rect2).has_point(at):
				_hot = i

	## The skill whose row is there, if points can go into it.
	func skill_at(at: Vector2) -> StringName:
		for row in rows:
			if row.points >= 0 and not row.locked and (row.rect as Rect2).has_point(at):
				return row.id
		return &""

	func _draw() -> void:
		HudKit.frame(self, &"panel", frame, 42.0)
		draw_rect(frame.grow(-22.0), Color("1f1a2299"))  # calms the stretched leather under the text
		HudKit.frame(self, &"strap", close_rect, 16.0)
		var left := frame.position.x + INSET
		var top := frame.position.y
		HudKit.picture(self, HudKit.PORTRAIT, Vector2(left + 43.0, top + 66.0), 88.0)
		var words := HudKit.Words.new()
		words.add(ROLES[_role] + " skills", Vector2(left + TEXT_X, top + 53.0), 37, HudKit.PAPER, 0, true)
		var shut := rows.filter(func(r: Dictionary) -> bool: return r.locked).size()
		words.add("All skills unlocked" if shut == 0 else "%d of %d unlocked" % [rows.size() - shut, rows.size()],
				Vector2(left + TEXT_X, top + 90.0), 19, HudKit.MUTED)
		if _role != Hero.Role.FISTS:
			words.add("%d skill point%s" % [points, "" if points == 1 else "s"], Vector2(close_rect.position.x - 26.0, top + 53.0), 24, HudKit.GOLD if points > 0 else HudKit.MUTED, 2, true)
			words.add("Click a skill to add one, right-click to take it back", Vector2(close_rect.position.x - 26.0, top + 90.0), 19, HudKit.MUTED, 2)
		# plates under the icons
		for i in rows.size():
			var r: Rect2 = rows[i].rect
			if i == _hot:
				draw_rect(r, Color(HudKit.GOLD, 0.13))
				draw_rect(Rect2(r.position, Vector2(3, r.size.y)), HudKit.GOLD)
			elif i % 2 == 0 and rows[i].id != &"quickening":
				draw_rect(r, Color(1, 1, 1, 0.032))
			draw_rect(Rect2(r.position, Vector2(r.size.x, _line)), HudKit.STITCH)
		if _hot == -2:
			draw_rect(close_rect.grow(-5.0), Color(HudKit.GOLD, 0.19))
		var mid := close_rect.get_center().y
		words.add("Close", Vector2(close_rect.position.x + 24.0, mid), 21, HudKit.PAPER, 0, true)
		HudKit.keycap(self, Vector2(close_rect.end.x - 45.0, mid), _close_key, HudKit.GOLD, 18, 62.0, words)
		for row in rows:
			var r: Rect2 = row.rect
			HudKit.icon(self, row.id, Rect2(r.position + Vector2(16, (r.size.y - ICON) * 0.5), Vector2(ICON, ICON)).abs(), row.locked)
		for row in rows:
			if row.locked:
				var r: Rect2 = row.rect
				HudKit.picture(self, HudKit.LOCK, r.position + Vector2(16 + ICON * 0.5, r.size.y * 0.5), 42.0)
		for row in rows:
			_row_text(row, words)
		words.draw(self)

	func _row_text(row: Dictionary, words: HudKit.Words) -> void:
		var r: Rect2 = row.rect
		var y := r.get_center().y
		var skill: Dictionary = SkillCatalog.SKILLS[row.id]
		var quick: bool = row.id == &"quickening"
		var bright: Color = HudKit.QUICK if quick else HudKit.PAPER
		var wide := r.size.x - TEXT_X - GLYPH_BAY - META - CAP - 42.0
		words.add(skill.name, Vector2(r.position.x + TEXT_X, y - 16.0), 24, HudKit.DIM if row.locked else bright, 0, true)
		words.add(skill.hint, Vector2(r.position.x + TEXT_X, y + 16.0), 19, HudKit.DIM if row.locked else HudKit.MUTED, 0, false, 0, wide)
		var right := r.end.x - CAP - 42.0
		if row.points >= 0 and not row.locked:
			var x := right - META - GLYPH_BAY * 0.5 - 10.0
			for i in PlayerProgress.MAX_RANK:
				var at := Vector2(x + (i - (PlayerProgress.MAX_RANK - 1) * 0.5) * PIP, y - 14.0)
				var gem := PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)])
				if i < row.points:
					draw_colored_polygon(gem, HudKit.GOLD)
				gem.append(gem[0])
				draw_polyline(gem, HudKit.GOLD if i < row.points or (i == row.points and points > 0) else HudKit.STITCH, 1.5, true)
			words.add(row.grown if row.points > 0 else SkillCatalog.growth_text(row.id, 1) + " each", Vector2(x, y + 15.0), 17, HudKit.GOLD if row.points > 0 else HudKit.DIM, 1, false, 0, GLYPH_BAY + 24.0)
		var one_line: bool = row.note == ""
		var ink := HudKit.DIM if row.locked else HudKit.PAPER
		words.add(row.meta, Vector2(right, y if one_line else y - 14.0), 21, ink, 2, true, 0, META)
		words.add(row.note, Vector2(right, y + 15.0), 19, HudKit.GOLD if row.locked else HudKit.MUTED, 2, false, 0, META)
		HudKit.tag(self, Vector2(r.end.x - 20.0 - CAP * 0.5, y), CAP, HudKit.key_caption(row.key),
				HudKit.DIM if row.locked else HudKit.GOLD, 18, words)
