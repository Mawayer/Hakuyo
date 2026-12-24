class_name EnemyBars
extends Control
## The name and HP bar over every ordinary enemy that is hurt or fighting (Astra pack 38, D213). The boss has the panel at the top
## instead. Drawn in three passes, all wells, all fills, then all names, so twelve enemies still
## batch into a few draw calls.

const BAR := Vector2(130, 9)
const HEAD := 1.45  ## m over the feet; a "hud_height" meta raises it for taller models
const FAR := 30.0  ## m from the camera, over the shoulder only; past this nobody can read it
const TOP := 74.0
const BOTTOM := 880.0  ## the skill bar begins here

class Track:
	var ghost := 1.0
	var hold := 0.0
	var value := 1.0

var shown := 0  ## bars drawn now; the tests read it
var _tracks := {}  # instance id -> Track
var _rows := []  # [distance, bar rect, value, ghost, label, who]
var _bodies := {}  # everyone in view, the hero too -> where they stand on the screen
var names := 0  ## names drawn; the tests read it


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## `blocked`: screen rects of HUD pieces the bars must not run into.
func tick(dt: float, blocked: Array[Rect2]) -> void:
	_rows.clear()
	_bodies.clear()
	var cam := get_viewport().get_camera_3d()
	if cam:
		for h: Node3D in get_tree().get_nodes_in_group("hero"):
			_add_body(cam, h)
	var view := get_viewport_rect().grow(-20.0)
	var seen := {}
	for node in get_tree().get_nodes_in_group("enemy"):
		var m := node as Monster
		if m == null or m.is_in_group("boss") or m.state == Monster.State.DEAD or not m.visible:
			continue
		var id := m.get_instance_id()
		var t: Track = _tracks.get(id)
		var value := clampf(m.hp / maxf(m.max_hp, 1.0), 0.0, 1.0)
		if t == null:
			t = Track.new()
			t.value = value
			t.ghost = value
		seen[id] = t
		if value < t.value:
			t.hold = 0.3
		t.value = value
		t.hold = maxf(t.hold - dt, 0.0)
		t.ghost = maxf(value, t.ghost if t.hold > 0.0 else move_toward(t.ghost, value, dt * 0.8))
		if cam == null:
			continue
		_add_body(cam, m)
		if not wanted(m):
			continue
		var at := m.get_global_transform_interpolated().origin + Vector3(0, float(m.get_meta("hud_height", HEAD)), 0)
		if cam.is_position_behind(at):
			continue
		var far := cam.global_position.distance_to(at)
		var p := cam.unproject_position(at)
		var r := Rect2((p - Vector2(BAR.x * 0.5, BAR.y)).round(), BAR)
		var plate := r.grow_individual(4, 28, 4, 4)
		if (far > FAR and cam.projection == Camera3D.PROJECTION_PERSPECTIVE) or p.y < TOP or p.y > BOTTOM or not view.encloses(plate) \
				or blocked.any(func(b: Rect2) -> bool: return b.intersects(plate)):
			continue
		_rows.append([far, r, value, t.ghost, str(m.get_meta("kind_label", "Hooded Cultist")), m])
	_tracks = seen
	if _rows.is_empty() and shown == 0:
		return
	shown = _rows.size()
	_rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])  # the nearest on top
	queue_redraw()


func _add_body(cam: Camera3D, who: Node3D) -> void:
	var feet := who.get_global_transform_interpolated().origin
	if cam.is_position_behind(feet):
		return
	var low := cam.unproject_position(feet)
	var tall := low.y - cam.unproject_position(feet + Vector3.UP * (float(who.get_meta("hud_height", HEAD)) - 0.3)).y
	if tall <= 0.0:  # right beside the camera its head may be behind the lens
		return
	_bodies[who] = Rect2(low.x - tall * 0.25, low.y - tall, tall * 0.5, tall)


## A name is written over nobody else's body; the bar alone may cross one.
func _covers_someone(name_rect: Rect2, whose: Node) -> bool:
	for who: Node in _bodies:
		if who != whose and (_bodies[who] as Rect2).intersects(name_rect):
			return true
	return false


## One that stands at its post, or sleeps, shows nothing until it has seen the hero or been hit.
static func wanted(m: Monster) -> bool:
	return m.state != Monster.State.IDLE or m.hp < m.max_hp


func _draw() -> void:
	for row: Array in _rows:
		HudKit.frame(self, &"well", (row[1] as Rect2).grow(4), 6.0)
	for row: Array in _rows:
		HudKit.bar(self, row[1], row[2], HudKit.ENEMY, row[3], false)
	# in a crowd the nearest names win, and none runs over a nearer bar; every bar stays
	var words := HudKit.Words.new()
	var taken: Array[Rect2] = []
	names = 0
	for i in range(_rows.size() - 1, -1, -1):
		var r: Rect2 = _rows[i][1]
		var wide := HudKit.width(_rows[i][4], 18, true)
		var name_rect := Rect2(r.get_center().x - wide * 0.5, r.position.y - 27, wide, 20)
		if _covers_someone(name_rect, _rows[i][5]) or taken.any(func(o: Rect2) -> bool: return o.intersects(name_rect)):
			taken.append(r.grow(4))
			continue
		names += 1
		taken.append(name_rect)
		taken.append(r.grow(4))
		words.add(_rows[i][4], Vector2(r.get_center().x, r.position.y - 16), 18, HudKit.PAPER, 1, true, 5)
	words.draw(self)
