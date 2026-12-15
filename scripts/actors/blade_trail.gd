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
const HISTORY := 0.065
const FADE := 0.05
## The ribbon covers the outer part of the blade: 0 = hilt, 1 = tip.
const FROM_FRAC := 0.4
const MAX_SAMPLES := 24
const PEAK_ALPHA := 0.62

var color := Color(0.96, 0.16, 0.26)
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
	if _age.is_empty():
		return
	for i in _age.size():
		_age[i] += delta
	while not _age.is_empty() and _age[0] > HISTORY:
		_inner.remove_at(0)
		_outer.remove_at(0)
		_age.remove_at(0)
	_imm.clear_surfaces()
	if _age.size() < 2:
		return
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _age.size():
		var a := _alpha(_age[i])
		var c := Color(color.r, color.g, color.b, a * PEAK_ALPHA)
		var edge := Color(color.r, color.g, color.b, 0.0)
		# the tip edge is the bright one, the inner edge fades to nothing: a soft blade streak
		_imm.surface_set_color(edge)
		_imm.surface_add_vertex(_inner[i])
		_imm.surface_set_color(c)
		_imm.surface_add_vertex(_outer[i])
	_imm.surface_end()


## 1 for a new sample, 0 at HISTORY; the oldest FADE seconds ease out.
static func _alpha(age: float) -> float:
	return clampf((HISTORY - age) / FADE, 0.0, 1.0)
