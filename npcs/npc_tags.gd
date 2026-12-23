class_name R1NpcTags
extends Control
## Name plates and the F marker over the townsfolk, in the pack 38 look (HudKit).
## All plates and the marker are painted once into one small texture and drawn from it in a single batch:
## outlined text is several draws per line, and drawing it live cost half a millisecond a frame.

const FULL := 9.0       ## plates fade out from here
const GONE := 15.0
const LIFT := 0.20      ## metres above the head
const CELL := Vector2(320, 64)
const CRISP := 2.0      ## the texture is painted at twice the size, so it stays sharp on larger screens

var root: R1Npcs
var _wide := {}
var _row := {}
var _sheet: SubViewport
var _art: Control
var _flat: Control
var _mark: Control      ## the F marker: painted once, then only moved
var _tex: Texture2D
var _drawn := []
var _pop := 0.0
var _owner: R1Npc       ## whose head the marker is over
var _box: Control
var _speaker: R1Npc
var _left := 0.0
var _shown := 0.0
var _long := 6.5
var _lines := PackedStringArray()
var _clear := {}        ## person -> 1 in the open, 0 behind a building
var _turn := 0
var _jobs := []         ## [row, top centre on screen, alpha]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_priority = 50
	for n in root.cast:
		_wide[n] = maxf(HudKit.width(n.data.name, 23, true), HudKit.width(n.data.role, 17)) + 20.0
		_row[n] = _row.size()
		_clear[n] = 1.0
	_sheet = SubViewport.new()
	_sheet.disable_3d = true
	_sheet.transparent_bg = true
	_sheet.size = Vector2i(Vector2(CELL.x, CELL.y * (_row.size() + 1)) * CRISP)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_sheet.canvas_transform = Transform2D(0.0, Vector2.ONE * CRISP, 0.0, Vector2.ZERO)
	_art = Control.new()
	_art.draw.connect(_paint)
	_sheet.add_child(_art)
	_flat = _layer(_draw_flat)
	var mix := CanvasItemMaterial.new()
	mix.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_flat.material = mix
	_flat.show()
	_mark = _layer(_draw_mark)
	_mark.material = mix
	_box = _layer(_draw_speech)
	_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_keep()


## Keep the painted sheet as a plain texture and drop its viewport.
func _keep() -> void:
	if DisplayServer.get_name() == "headless": return
	for i in 2: await RenderingServer.frame_post_draw
	var im := _sheet.get_texture().get_image()
	_tex = ImageTexture.create_from_image(im)
	_sheet.queue_free()
	_flat.queue_redraw()
	_mark.queue_redraw()


func _draw_mark() -> void:
	if _tex == null: return
	_mark.draw_texture_rect_region(_tex, Rect2(-CELL.x * 0.5, 0, CELL.x, CELL.y), Rect2(Vector2(0, CELL.y * _row.size()) * CRISP, CELL * CRISP))


func _layer(paint: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.hide()
	add_child(c)
	c.draw.connect(paint)
	return c


## The sheet: one row per person, then the marker.
func _paint() -> void:
	for n: R1Npc in _row:
		var at := Vector2(CELL.x * 0.5, CELL.y * _row[n] + 6.0)
		var plate := Rect2(at.x - _wide[n] * 0.5, at.y - 4.0, _wide[n], 53.0)
		_art.draw_style_box(_backing(), plate)
		HudKit.text(_art, n.data.name, at + Vector2(0, 12), 23, HudKit.PAPER, 1, true, 7)
		HudKit.text(_art, n.data.role, at + Vector2(0, 36), 17, HudKit.GOLD, 1, true, 7)
	# a bronze-edged F key on a leather tab, with a small point towards the head
	var c := Vector2(CELL.x * 0.5, CELL.y * _row.size() + 26.0)
	var word := "Talk"
	var w := 34.0 + 12.0 + HudKit.width(word, 18, true) + 30.0
	var box := Rect2(c.x - w * 0.5, c.y - 21.0, w, 42.0)
	_art.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 19), c + Vector2(9, 19), c + Vector2(0, 29)]), HudKit.STITCH)
	HudKit.frame(_art, &"strap", box, 13.0)
	HudKit.keycap(_art, Vector2(box.position.x + 30.0, c.y), "F", HudKit.PAPER, 18)
	HudKit.text(_art, word, Vector2(box.position.x + 54.0, c.y), 18, HudKit.PAPER, 0, true, 5)


## Dark, slightly see-through plate, so the words read over striped cloth, washing and nets.
func _backing() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(HudKit.DARK, 0.62)
	b.set_corner_radius_all(6)
	b.border_color = Color(HudKit.STITCH, 0.55)
	b.set_border_width_all(1)
	return b


func _draw_flat() -> void:
	if _tex == null: return
	for j: Array in _jobs:
		var a: float = j[2]
		_flat.draw_texture_rect_region(_tex, Rect2(j[1] - Vector2(CELL.x * 0.5, 0), CELL),
				Rect2(Vector2(0, CELL.y * j[0]) * CRISP, CELL * CRISP), Color(a, a, a, a))


func say(n: R1Npc) -> void:
	_speaker = n
	_shown = 0.0
	_lines = _wrap(n.data.line, 900.0 - 88.0)
	_left = maxf(6.5, n.data.line.length() / 46.0 + 3.5)
	_long = _left


func hush() -> void:
	_speaker = null
	_box.hide()


func _wrap(text: String, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if not line.is_empty() and HudKit.width(longer, 21) > wide:
			out.append(line)
			line = word
		else: line = longer
	out.append(line)
	return out


func _process(dt: float) -> void:
	_left -= dt
	_shown += dt * 46.0
	if _speaker and _left <= 0.0: root.stop_talk()
	_box.visible = _speaker != null
	if _speaker: _box.queue_redraw()
	_place(dt)


func _place(dt: float) -> void:
	var who: R1Npc = root.nearest if root.nearest and root.nearest.state != "talk" else null
	if who and who != _owner:
		_owner = who
		_pop = 0.0
	_pop = move_toward(_pop, 1.0 if who else 0.0, dt * 7.0)
	_jobs.clear()
	_mark.visible = false
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var list: Array[R1Npc] = []
	for n in root.cast:
		if n.visible and n.distance < GONE: list.append(n)
	if list.size() > 1: list.sort_custom(func(a: R1Npc, b: R1Npc) -> bool: return a.distance < b.distance)
	_peek(cam, list, dt)
	var taken: Array[Rect2] = []
	for n in list:
		var top := n.global_position + Vector3.UP * (n.height() + LIFT)
		if cam.is_position_behind(top): continue
		var at := cam.unproject_position(top)
		var wide: float = _wide[n]
		var main := n == _owner and _pop > 0.01
		var r := Rect2(at.x - wide * 0.5, at.y - 52.0 - 54.0 * float(main), wide, 52.0 + 54.0 * float(main))
		if main: # the one with the prompt always stays on screen
			r.position.x = clampf(r.position.x, 8.0, size.x - r.size.x - 8.0)
			r.position.y = clampf(r.position.y, 8.0, size.y - r.size.y - 8.0)
		for again in 6: # moving off one plate can land on another: repeat until it is clear
			var moved := false
			for t in taken:
				if r.intersects(t):
					r.position.y = t.position.y - r.size.y - 4.0
					moved = true
			if not moved: break
		taken.append(r)
		var plate := Vector2(r.position.x + wide * 0.5, r.end.y - 48.0)
		var fade: float = clampf(inverse_lerp(GONE, FULL, n.distance), 0.0, 1.0) * _clear[n]
		if not main: fade *= 1.0 - 0.65 * _pop # others step back while a prompt is up
		if fade > 0.02: _jobs.append([_row[n], (plate - Vector2(0, 6)).snappedf(0.25), snappedf(fade, 0.01)])
		if main:
			var ease_pop := 1.0 - pow(1.0 - _pop, 3.0)
			var bob := -29.0 - 2.0 * sin(Time.get_ticks_msec() * 0.0042) + (1.0 - ease_pop) * 14.0
			_mark.visible = true
			_mark.position = plate + Vector2(0, bob - 26.0)
			_mark.modulate = Color(ease_pop, ease_pop, ease_pop, ease_pop)
	if _jobs != _drawn: # nothing moved, nothing to redraw
		_drawn = _jobs.duplicate()
		_flat.queue_redraw()


## Names hide behind buildings: one sight line every sixth frame, taking turns.
func _peek(cam: Camera3D, list: Array[R1Npc], dt: float) -> void:
	if list.is_empty(): return
	for m in list: _clear[m] = move_toward(_clear[m], 0.0 if m.get_meta("hidden", false) and not m.in_reach else 1.0, dt * 4.0)
	_turn += 1
	if _turn % 6: return
	var n := list[_turn / 6 % list.size()]
	var ray := PhysicsRayQueryParameters3D.create(cam.global_position, n.global_position + Vector3.UP * maxf(n.height() + 0.1, 1.35), 1) # above their own collision box
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL: ray.from = ray.to + cam.global_basis.z * 14.0
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
	n.set_meta("hidden", not hit.is_empty())


func _draw_speech() -> void:
	if _speaker == null: return
	var k := clampf(minf(_left / 0.25, (_long - _left) / 0.2), 0.0, 1.0)
	var w := 900.0
	var h := 106.0 + 28.0 * _lines.size()
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y - 80.0 - h + (1.0 - k) * 24.0, w, h)
	HudKit.frame(_box, &"panel", r, 26.0)
	HudKit.text(_box, _speaker.data.name, r.position + Vector2(44, 38), 25, HudKit.GOLD, 0, true, 6)
	HudKit.text(_box, _speaker.data.role, r.position + Vector2(w - 44, 38), 17, HudKit.MUTED, 2, false, 5)
	_box.draw_line(r.position + Vector2(44, 60), r.position + Vector2(w - 44, 60), Color(HudKit.STITCH, 0.8), 1.5)
	var left := int(_shown)
	for i in _lines.size():
		if left <= 0: break
		HudKit.text(_box, _lines[i].left(left), r.position + Vector2(44, 88 + 28 * i), 21, HudKit.PAPER, 0, false, 5)
		left -= _lines[i].length()
