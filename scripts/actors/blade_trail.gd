class_name BladeTrail
extends MeshInstance3D
## A short ribbon that follows the sword's outer blade while a cut's hit window is open
## (Astra brief 03). It shows where the blade really is, under the crescent arc that shows
## the cut's measured shape; damage still comes from the swept hit test, not from this.
##
## Samples are aged in game ticks, so hit stop (a slowed time scale) freezes it with the
## action. It never joins two swings (clear() on every new swing) and fades out by itself
## once samples stop coming (interrupted swing, window closed).

## Seconds of blade path kept, and the share of that history over which the tail fades.
const HISTORY := 0.11
const FADE := 0.1
## The ribbon covers the outer part of the blade: 0 = hilt, 1 = tip.
const FROM_FRAC := 0.4
const MAX_SAMPLES := 24
const PEAK_ALPHA := 0.8

var color := Color(0.96, 0.16, 0.26)
## The other hand's blade: this trail draws both, in one draw call.
var partner: BladeTrail
var _inner := PackedVector3Array()
var _outer := PackedVector3Array()
var _age := PackedFloat32Array()
var _imm := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _imm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.disable_fog = true
	m.render_priority = 22  # over the crescent arcs (20), under sparks (30)
	material_override = m
	global_transform = Transform3D.IDENTITY


## Adds this tick's blade (hilt-to-tip points in world space).
func add(hilt: Vector3, tip: Vector3) -> void:
	_inner.append(hilt.lerp(tip, FROM_FRAC))
	_outer.append(tip)
	_age.append(0.0)
	if _age.size() > MAX_SAMPLES:
		_inner.remove_at(0)
		_outer.remove_at(0)
		_age.remove_at(0)


func clear() -> void:
	_inner.clear()
	_outer.clear()
	_age.clear()
	_imm.clear_surfaces()


func has_samples() -> bool:
	return not _age.is_empty()


## One game tick: ages the samples, drops the old ones, redraws.
func tick(delta: float) -> void:
	if _age.is_empty() and (partner == null or partner._age.is_empty()):
		return
	_grow_old(delta)
	if partner: partner._grow_old(delta)
	_imm.clear_surfaces()
	if _age.size() < 2 and (partner == null or partner._age.size() < 2):
		return
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_draw_sheet(self)
	if partner: _draw_sheet(partner)
	_imm.surface_end()


func _grow_old(delta: float) -> void:
	for i in _age.size():
		_age[i] += delta
	while not _age.is_empty() and _age[0] > HISTORY:
		_inner.remove_at(0)
		_outer.remove_at(0)
		_age.remove_at(0)


## A sheet of the blade's colour that fades toward the hilt, with a thin bright edge along the tips.
func _draw_sheet(t: BladeTrail) -> void:
	var c := t.color
	var edge := c.lerp(Color.WHITE, 0.75)
	for i in range(1, t._age.size()):
		var was := _alpha(t._age[i - 1])
		var now := _alpha(t._age[i])
		var a := t._inner[i - 1]
		var b := t._outer[i - 1]
		var d := t._inner[i]
		var e := t._outer[i]
		_band(a, b, d, e, Color(c, 0.0), Color(c, was * PEAK_ALPHA), Color(c, now * PEAK_ALPHA))
		_band(a.lerp(b, 0.88), b, d.lerp(e, 0.88), e, Color(edge, 0.0), Color(edge, was), Color(edge, now))


## The piece between two samples: `faint` on the hilt side, `was` and `now` along the tips.
func _band(a: Vector3, b: Vector3, c: Vector3, d: Vector3, faint: Color, was: Color, now: Color) -> void:
	for v: Array in [[a, faint], [b, was], [c, faint], [c, faint], [b, was], [d, now]]:
		_imm.surface_set_color(v[1])
		_imm.surface_add_vertex(v[0])


## 1 for a new sample, 0 at HISTORY; the oldest FADE seconds ease out.
static func _alpha(age: float) -> float:
	return clampf((HISTORY - age) / FADE, 0.0, 1.0)
