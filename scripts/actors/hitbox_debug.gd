extends MeshInstance3D
## F2 hitbox view. Draws, on top of everything:
##  - each character's hurt capsule (white = hero, violet = monster),
##  - the hero's blade every frame of the current / last swing (red lines, tip path),
##  - the monster's hand segment through its swipe (violet),
##  - the live blade / hand (bright), and a yellow cross where each hit landed,
##  - the shield as a disc with its face direction: cyan while blocking, faint grey otherwise.
##    Blocked = the swipe touches the disc, or reaches the body through it (the shield is
##    between the hand and the body's centre line). It flashes yellow where it stopped a hit.
## Only builds geometry while F2 is on.

const RING := 12

var _im := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	mesh = _im
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.render_priority = 10
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void:
		visible = on
		if not on:
			_im.clear_surfaces())


func _process(_delta: float) -> void:
	if not visible:
		return
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_LINES)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m.state != Monster.State.DEAD:
			_capsule(m.hurt_capsule(), Color(0.8, 0.5, 1.0, 0.9))
		_sweep(m.debug_sweep, Color(0.75, 0.35, 1.0, 0.75), false)
		var hs := m.visual.hand_segment()
		if not hs.is_empty():
			_line(hs[0], hs[1], Color(1, 0.6, 1))
			_ring(hs[1], hs[2], Vector3.UP, Color(1, 0.6, 1))
		for p in m.debug_hits:
			_cross(p, Color(1, 0.9, 0.2))
	if hero:
		_capsule(hero.hurt_capsule(), Color(1, 1, 1, 0.9) if not hero.is_invulnerable() else Color(0.4, 1, 1, 0.9))
		_sweep(hero.debug_sweep, Color(1, 0.3, 0.3, 0.8), true)
		var b := hero.visual.blade_world()
		if not b.is_empty():
			_line(b[0], b[1], Color(1, 1, 0.4))
		for p in hero.debug_hits:
			_cross(p, Color(1, 0.9, 0.2))
		var sd := hero.visual.shield_disc()
		if not sd.is_empty():
			var flash := Time.get_ticks_msec() - hero.debug_block_ms < 350
			var col := Color(1, 0.9, 0.2) if flash else (Color(0.3, 1, 1) if hero.state == Hero.State.BLOCK else Color(0.75, 0.75, 0.75, 0.35))
			_ring(sd[0], sd[2], sd[1], col)
			_ring(sd[0], float(sd[2]) * 0.5, sd[1], col)
			_line(sd[0], sd[0] + (sd[1] as Vector3) * 0.25, col)
			if flash:
				_cross(hero.debug_block_at, Color(1, 0.9, 0.2))
	_im.surface_end()


func _sweep(poses: PackedVector3Array, col: Color, tip_path: bool) -> void:
	var n := poses.size() / 2
	for i in n:
		_line(poses[i * 2], poses[i * 2 + 1], col)
		if tip_path and i > 0:
			_line(poses[i * 2 - 1], poses[i * 2 + 1], Color(1, 0.85, 0.85))


func _capsule(cap: Array, col: Color) -> void:
	var a: Vector3 = cap[0]
	var b: Vector3 = cap[1]
	var r: float = cap[2]
	var axis := (b - a).normalized()
	_ring(a, r, axis, col)
	_ring(b, r, axis, col)
	_ring((a + b) * 0.5, r, axis, col)
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var side2 := axis.cross(side)
	for s in [side, -side, side2, -side2]:
		_line(a + s * r, b + s * r, col)
	_line(a, a - axis * r, col)
	_line(b, b + axis * r, col)


func _ring(c: Vector3, r: float, axis: Vector3, col: Color) -> void:
	var u := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in RING:
		var a0 := TAU * i / RING
		var a1 := TAU * (i + 1) / RING
		_line(c + (u * cos(a0) + v * sin(a0)) * r, c + (u * cos(a1) + v * sin(a1)) * r, col)


func _cross(p: Vector3, col: Color) -> void:
	for d in [Vector3(0.08, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.08)]:
		_line(p - d, p + d, col)


func _line(a: Vector3, b: Vector3, col: Color) -> void:
	_im.surface_set_color(col)
	_im.surface_add_vertex(a)
	_im.surface_set_color(col)
	_im.surface_add_vertex(b)
