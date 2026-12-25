// The grass on top of a floating isle.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = texture(noise, pos.xz * 0.05).rgb;
	vec3 b = texture(noise, pos.xz * 0.23).rgb;
	vec3 c = mix(vec3(0.10, 0.36, 0.13), vec3(0.42, 0.63, 0.13), clamp(a.g + 0.4 * (b.g - 0.5), 0.0, 1.0));
	ALBEDO = air(c * SUNLIT * (0.85 + 0.25 * b.r), pos, CAMERA_POSITION_WORLD);
}
