class_name LowWater
extends Node3D
## The sea off Shipwreck Beach, which draws back when the bell rings: a strip of wet sand slides out from
## under the surf for eight seconds, can be walked on, and is covered again. After the Warden it stays.

const TIME := 8.0
const FROM := Vector3(41.0, -0.12, -8.6)  ## the middle of the waterline
const WIDE := 34.0
const DEEP := 13.0

signal back  ## the water came home

var out := 0.0  ## 0 covered, 1 dry
var forever := false
var _left := 0.0
var _mat: ShaderMaterial
var _floor: CollisionShape3D
var _shores: Array[ShaderMaterial] = []

const TIDE_LINE := "float h=pos.y+wave;"  ## where the island's ground shader paints the surf by height


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE, DEEP + 3.0)
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = """shader_type spatial;
render_mode unshaded, depth_prepass_alpha;
uniform float dry = 0.0;
float h(vec2 p){ return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p){ vec2 f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(p), h(p+vec2(1,0)), f.x), mix(h(p+vec2(0,1)), h(p+vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 p = UV * vec2(34.0, 16.0);
	float edge = dry * 1.04 - UV.y + (soft(p * 0.45 + TIME * 0.2) - 0.5) * 0.14 - pow(abs(UV.x - 0.5) * 2.0, 6.0) * 0.5;
	float ripple = soft(vec2(p.x * 0.6, p.y * 3.0 + soft(p) * 2.0));
	vec3 sand = mix(vec3(0.42, 0.30, 0.30), vec3(0.66, 0.50, 0.42), ripple * 0.7 + soft(p * 4.0) * 0.3);
	sand = mix(sand, vec3(0.80, 0.52, 0.50), smoothstep(0.62, 0.8, soft(p * 0.7 + 9.0)) * 0.45);
	ALBEDO = mix(vec3(1.0, 0.93, 0.88), sand, smoothstep(0.015, 0.06, edge));
	ALPHA = step(0.0, edge) * smoothstep(0.0, 0.05, UV.y + 0.02);
}"""
	plane.material = _mat
	var sheet := MeshInstance3D.new()
	sheet.mesh = plane
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = FROM + Vector3(0, 0, DEEP * 0.5 - 1.5)
	add_child(sheet)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	_floor = CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(WIDE, 0.4, DEEP + 3.0)
	_floor.shape = slab
	_floor.disabled = true
	body.add_child(_floor)
	add_child(body)
	body.position = sheet.position - Vector3(0, 0.2, 0)
	visible = false


## The first metres of sea are painted on the beach itself, so the ground's own shader has to let its
## waterline down with the tide. `coast` is the island.
func join_shore(coast: Node) -> void:
	for m: MeshInstance3D in coast.find_children("*", "MeshInstance3D", true, false):
		for i in m.get_surface_override_material_count() if m.mesh else 0:
			var mat := m.get_active_material(i) as ShaderMaterial
			if mat == null or mat in _shores or mat.shader == null:
				continue
			var code := mat.shader.code
			if code.contains(TIDE_LINE):
				mat.shader.code = code.replace(TIDE_LINE, TIDE_LINE + """
   float low=ebb*step(-.27,pos.y)*(1.-smoothstep(%.1f,%.1f,abs(p.x-%.1f)))*smoothstep(-24.,-20.,p.y);
   g=mix(g,vec3(.60,.46,.40),.75*low*(1.-smoothstep(.0,.32,pos.y)));
   h+=low*.55;""" % [WIDE * 0.5 - 3.0, WIDE * 0.5 + 1.0, FROM.x]).replace("void vertex()", "uniform float ebb=0.;\nvoid vertex()")
			elif not code.contains("uniform float ebb"):
				continue
			_shores.append(mat)
			mat.set_shader_parameter("ebb", 0.0)
	if _shores.is_empty():
		push_error("[LowWater] the island's ground shader has no tide line to move")


func draw_back() -> void:
	_left = TIME


func is_dry() -> bool:
	return out > 0.8


## Whether a place is on the strip the sea takes back.
static func covers(p: Vector3) -> bool:
	return p.z > FROM.z + 0.6 and absf(p.x - FROM.x) < WIDE * 0.5 + 2.0 and p.y < 1.0


func _physics_process(delta: float) -> void:
	var want := 1.0 if forever or _left > 0.0 else 0.0
	_left -= delta
	if out == want:
		return
	var was := out
	out = move_toward(out, want, delta / (1.1 if want > 0.0 else 1.5))
	_mat.set_shader_parameter("dry", out)
	for m in _shores:
		m.set_shader_parameter("ebb", smoothstep(0.0, 0.6, out))
	visible = out > 0.0
	_floor.set_deferred("disabled", out < 0.05)
	if was >= 0.6 and out < 0.6:
		back.emit()
