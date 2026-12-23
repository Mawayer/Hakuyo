class_name InventoryWindow
extends CanvasLayer
## The inventory (I): the hero with his six gear slots and four looks on the left, the bag on the right
## with tabs for materials, quest items and the wardrobe. The game runs on behind it.
##
## Drag a piece onto the hero or onto another slot; a right click or a double click wears, uses or takes
## off what is under the mouse; the potion key over a potion keeps that one on the key; dragging something
## out of the window asks to throw it away. I, Esc or its button closes it.

const GROUP := &"inventory_window"
const SCRIM := Color("0c0d1ac9")
const FADE := 0.14
const DRAG_FROM := 7.0  ## pixels the mouse moves before a press becomes a drag
## Keys that open or change something the window would cover: it closes and lets them through.
const CLOSED_BY := [KEY_F1, KEY_F3, KEY_H, KEY_T, KEY_B, KEY_N]
enum Tab { BAG, MATERIALS, QUEST, LOOKS }

var page: InventoryPage
var preview: InventoryPreview
var tip: InventoryTip
var asking := {}  ## what is about to be thrown away: {"cell", "id", "n"}
var drag := {}  ## the spot a drag started on, with its "id"
var _scrim: ColorRect
var _sheet: Control
var _hero: Hero
var _open := 0.0
var _press := {}
var _press_at := Vector2.ZERO
var _turning := false
var _changed := false


func _ready() -> void:
	layer = 24
	add_to_group(GROUP)
	add_to_group(&"modal_window")
	_scrim = ColorRect.new()
	_scrim.color = SCRIM
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_force_pass_scroll_events = false
	_scrim.gui_input.connect(_on_gui_input)
	add_child(_scrim)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.add_child(_sheet)
	_sheet.add_child(InventoryPage.Backdrop.new())
	preview = InventoryPreview.new()
	_sheet.add_child(preview)
	page = InventoryPage.new()
	page.window = self
	_sheet.add_child(page)
	tip = InventoryTip.new()
	tip.window = self
	_sheet.add_child(tip)
	visible = false
	_warm.call_deferred()


func _exit_tree() -> void:
	Game.register_mouse_blocker(GROUP, false)


## While the game loads: builds the hero's model and draws the window once, too faint to see, so that its
## art and letters are ready. Done at the first opening it stopped a fight for 0.4 s.
func _warm() -> void:
	_hero = get_tree().get_first_node_in_group("hero") as Hero
	if _hero == null or visible:
		return
	preview.warm(_hero)
	set_process(false)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.modulate.a = 0.01
	for which: Tab in [Tab.LOOKS, Tab.QUEST, Tab.BAG]:
		page.tab = which
		page.refresh(_hero)
		if which == Tab.BAG:
			var full := page.spots.filter(func(s: Dictionary) -> bool: return s.has("id"))
			page.hot = full[0] if not full.is_empty() else {}
			tip.refresh(Vector2(860, 330))
		visible = true
		await get_tree().process_frame
		if not is_inside_tree():
			return
	page.hot = {}
	visible = false
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)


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
	_open = 0.0
	_scrim.modulate.a = 0.0
	_changed = false
	_drop_all()
	page.say("")
	Game.register_mouse_blocker(GROUP, true)
	Game.bag().changed.connect(_on_changed)
	Game.gear_changed.connect(_on_changed)
	preview.show_hero(_hero)
	page.refresh(_hero)


func close() -> void:
	if not visible:
		return
	_drop_all()  # first: hiding lets go of the mouse button, which must not drop what he drags
	visible = false
	preview.rest()
	Game.register_mouse_blocker(GROUP, false)
	for b: Inventory in [Game.story_bag, Game.arena_bag]:
		if b.changed.is_connected(_on_changed):
			b.changed.disconnect(_on_changed)
	if Game.gear_changed.is_connected(_on_changed):
		Game.gear_changed.disconnect(_on_changed)
	if _changed:
		Game.save_wanted.emit()


func hero() -> Hero:
	return _hero


func _on_changed() -> void:
	_changed = true
	if is_instance_valid(_hero):
		preview.dress(_hero)


func _drop_all() -> void:
	drag = {}
	_press = {}
	asking = {}
	_turning = false


# ---------------------------------------------------------------- input
# before Game's own Esc, which would pause
func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"inventory"):
		if get_tree().paused:
			return
		toggle()
	elif visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		if not asking.is_empty():
			asking = {}
		elif not drag.is_empty():
			_drop_all()
		else:
			close()
	elif visible and event.is_action_pressed(&"use_potion"):
		_pin()
	elif visible and event is InputEventKey and event.pressed \
			and ((event as InputEventKey).physical_keycode in CLOSED_BY or event.is_action_pressed(&"camera_toggle")):
		close()
		return  # the key goes on and does its own thing, with nothing under the window
	else:
		return
	get_viewport().set_input_as_handled()


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var motion := event as InputEventMouseMotion
	if motion:
		if _turning:
			preview.turn(motion.relative.x)
		elif not _press.is_empty() and drag.is_empty() and motion.position.distance_to(_press_at) > DRAG_FROM and _press.has("id") \
				and _press.kind in ["cell", "gear", "look", "card"] and not _press.get("locked", false):
			drag = _press
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	var spot := page.spot_at(click.position)
	if click.button_index == MOUSE_BUTTON_RIGHT:
		if click.pressed and not drag.is_empty():
			_drop_all()
		elif click.pressed and asking.is_empty():
			_answer(_quick(spot))
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press = spot
			_press_at = click.position
			_turning = spot.get("kind") == "stage"
			if click.double_click and asking.is_empty() and spot.has("id"):
				_press = {}
				_answer(_quick(spot))
		else:
			var from := _press
			var held := drag
			_press = {}
			drag = {}
			_turning = false
			if not held.is_empty():
				_answer(_drop(held, spot, click.position))
			elif _same(from, spot):
				_click(spot)


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and a.kind == b.get("kind") and a.get("key") == b.get("key")


## The buttons. They act on release: closing on the press would hand that press to the hero.
func _click(spot: Dictionary) -> void:
	match spot.get("kind"):
		"yes":
			var cell: Dictionary = Game.bag().cells[asking.cell]
			if cell.get("id") == asking.id:
				Game.bag().take_from(asking.cell, asking.n)
				page.say("Thrown away: %s" % ItemDB.title(asking.id))
			asking = {}
		"no": asking = {}
		"close": close()
		"tab":
			page.tab = spot.key
		"sort": Game.bag().sort()
		"eye": Game.wardrobe().set_show_helmet(not Game.wardrobe().show_helmet)


## Shows why something didn't work.
func _answer(problem: String) -> void:
	if problem != "":
		page.say(problem, true)


## Right click or double click.
func _quick(spot: Dictionary) -> String:
	if not spot.has("id"):
		return ""
	var id: StringName = spot.id
	match spot.kind:
		"cell":
			if ItemDB.type(id) == "gear":
				return Game.equip_cell(spot.key)
			if ItemDB.type(id) in ["material", "salvage"]:
				return ""
			return _hero.use_item(id)
		"gear": return Game.take_off(spot.key)
		"look": Game.wardrobe().take_off(spot.key)
		"card":
			if spot.locked:
				return "Locked: %s" % ItemDB.row(id).source
			if Game.wardrobe().item_in(ItemDB.slot(id)) == id:
				Game.wardrobe().take_off(ItemDB.slot(id))
			else:
				Game.wardrobe().wear(id)
	return ""


## The end of a drag.
func _drop(from: Dictionary, to: Dictionary, at: Vector2) -> String:
	var id: StringName = from.id
	var kind: String = to.get("kind", "")
	var on_hero: bool = kind in ["gear", "look", "stage"]
	match from.kind:
		"cell":
			if Game.bag().cells[from.key].get("id") != id:
				return ""  # used up meanwhile
			if kind == "cell" and page.tab == Tab.BAG:
				Game.bag().move(from.key, to.key)
			elif on_hero:
				if ItemDB.type(id) != "gear":
					return _hero.use_item(id) if kind == "stage" else "That isn't worn"
				if kind == "gear" and to.key != ItemDB.slot(id):
					return "That goes in %s" % ItemDB.SLOT_NAMES[ItemDB.slot(id)]
				return Game.equip_cell(from.key)
			elif not page.frame.has_point(at):
				asking = {"cell": from.key, "id": id, "n": Game.bag().cells[from.key].n}
		"gear":
			if kind == "cell" or kind == "bag":
				return Game.take_off(from.key, to.get("key", -1) if page.tab == Tab.BAG and kind == "cell" else -1)
		"look":
			if not on_hero:
				Game.wardrobe().take_off(from.key)
		"card":
			if on_hero:
				Game.wardrobe().wear(id)
	return ""


func _pin() -> void:
	var spot := page.hot
	var id: StringName = spot.get("id", &"")
	if ItemDB.type(id) != "potion":
		return
	Game.bag().pin_potion(id)
	var key := HudKit.key_caption(Controls.key_label(&"use_potion"))
	page.say("%s always drinks %s" % [key, ItemDB.title(id)] if Game.bag().potion_pin == id else "%s picks the best potion again" % key)


func _process(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(_hero) or _hero.state == Hero.State.DEAD:
		close()
		return
	_open = minf(_open + delta / FADE, 1.0)
	var eased := 1.0 - pow(1.0 - _open, 3.0)
	_scrim.modulate.a = eased
	_sheet.position.y = roundf((1.0 - eased) * 14.0)
	var mouse := _sheet.get_local_mouse_position()
	page.hover(mouse)
	page.tick(delta)
	page.refresh(_hero)
	tip.refresh(mouse)
	var hand: bool = not drag.is_empty() or page.hot.get("kind", "stage") not in ["stage", "bag"]
	_scrim.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hand else Control.CURSOR_ARROW
