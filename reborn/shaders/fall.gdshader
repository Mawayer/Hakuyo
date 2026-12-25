// Water going over the edge.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float l = UV.y * 6.0;
	float a = texture(noise, vec2(UV.x * 0.55, l * 0.085 - TIME * 0.36)).g;
	float b = texture(noise, vec2(UV.x * 1.4 + 0.3, l * 0.05 - TIME * 0.62)).r;
	float k = smoothstep(0.38, 0.72, a * 0.6 + b * 0.55);
	vec3 c = mix(vec3(0.30, 0.74, 0.88), vec3(1.1, 1.1, 1.08), k);
	float side = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
	ALPHA = side * (0.55 + 0.42 * k) * smoothstep(1.0, 0.75, UV.y);
}
