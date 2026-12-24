class_name HudPiece
extends Control
## One part of the HUD that can be moved, sized and hidden by itself (D230). It holds what it shows, which draws at its
## usual place on the 1920 x 1080 canvas; the piece shifts and scales all of it together. So nothing inside has to know
## where the player wants it. Its own `visible` is the player's choice; what it holds comes and goes as the game says.
## Where each stands is in user://hud.cfg, one section a piece: move=Vector2(0, -40), zoom=1.2, shown=true.

const GROUP := &"hud_piece"
const FILE := "user://hud.cfg"
const ZOOM_LEAST := 0.5
const ZOOM_MOST := 2.0

static var layout := {}  ## id -> {move, zoom, shown}; only what differs from the usual place
static var _read := false

var id := &""
var move := Vector2.ZERO
var zoom := 1.0
var shown := true
var bounds := Callable()  ## its place on the canvas, for a piece whose parts fill the screen


## `hinge`: the point that stays where it is when the piece grows, usually its corner nearest to the screen's.
func _init(called := &"", hinge := Vector2.ZERO) -> void:
	id = called
	name = String(called).to_pascal_case()
	pivot_offset = hinge
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	add_to_group(GROUP)
	if not _read:
		_read = true
		if not Game.automated:
			read_layout(FILE)
	_take_place()


## Where it is before the player moved it: round everything it shows now. Empty when it shows nothing.
func home() -> Rect2:
	if bounds.is_valid():
		return bounds.call()
	var out := Rect2()
	for c in get_children():
		if c is Control and c.visible and c.size != Vector2.ZERO:
			var r := Rect2(c.position, c.size)
			out = r if out.size == Vector2.ZERO else out.merge(r)
	return out


func on_screen() -> Rect2:
	return get_transform() * home() if visible else Rect2()


func _take_place() -> void:
	var it: Dictionary = layout.get(id, {})
	move = it.get("move", Vector2.ZERO)
	zoom = clampf(it.get("zoom", 1.0), ZOOM_LEAST, ZOOM_MOST)
	shown = it.get("shown", true)
	offset_left = move.x
	offset_right = move.x
	offset_top = move.y
	offset_bottom = move.y
	scale = Vector2.ONE * zoom
	visible = shown


## Puts a piece somewhere else at once. Keep it with write_layout().
static func put(called: StringName, to: Vector2, size_by := 1.0, show_it := true) -> void:
	if to == Vector2.ZERO and size_by == 1.0 and show_it:
		layout.erase(called)
	else:
		layout[called] = {"move": to, "zoom": size_by, "shown": show_it}
	_all_take_place()


## Everything back to its usual place.
static func reset_layout() -> void:
	layout.clear()
	_all_take_place()


static func _all_take_place() -> void:
	for p: HudPiece in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUP):
		p._take_place()


static func write_layout(path := FILE) -> void:
	var cfg := ConfigFile.new()
	for called: StringName in layout:
		for key: String in layout[called]:
			cfg.set_value(called, key, layout[called][key])
	cfg.save(path)


static func read_layout(path := FILE) -> void:
	layout.clear()
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for called in cfg.get_sections():
			var to: Variant = cfg.get_value(called, "move", Vector2.ZERO)
			var by: Variant = cfg.get_value(called, "zoom", 1.0)
			layout[StringName(called)] = {"move": to if to is Vector2 else Vector2.ZERO, "zoom": float(by) if by is float or by is int else 1.0,
					"shown": cfg.get_value(called, "shown", true) != false}
	_all_take_place()


## What the pieces are told every frame.
class Now:
	var hero: Hero
	var dead := false
	var stats_open := false  ## F3's column is up, at the left
	var level := 1
