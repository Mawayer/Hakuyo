// The warm springs: clear at the lip, deep turquoise in the middle, light playing over it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
varying float edge;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	edge = COLOR.r;
}
void fragment() {
	vec2 p = pos.xz * 0.075;
	vec2 bend = texture(noise, p * 0.7 + TIME * 0.02).rg - 0.5;
	float a = texture(noise, p + bend * 0.12 + vec2(TIME * 0.018, 0.0)).b;
	float b = texture(noise, p * 1.35 - bend * 0.10 - vec2(0.0, TIME * 0.022)).b;
	float net = pow(min(a, b) * 0.5 + a * b * 0.6, 1.5);
	vec3 c = mix(vec3(0.02, 0.40, 0.52), vec3(0.18, 0.80, 0.78), smoothstep(0.25, 1.0, edge));
	c += vec3(0.55, 0.95, 0.85) * net * (0.35 + 0.45 * edge);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - pos);
	vec3 n = normalize(vec3(bend.x * 0.5, 1.0, bend.y * 0.5));
	float f = pow(1.0 - max(dot(eye, n), 0.0), 3.0);
	c = mix(c, vec3(0.66, 0.80, 1.0), f * 0.62);
	c += vec3(1.4, 1.15, 0.85) * pow(max(dot(reflect(-eye, n), SUN), 0.0), 130.0) * 1.6;
	float foam = smoothstep(0.90, 0.985, edge + 0.07 * sin(TIME * 1.1 + pos.x * 1.7 + pos.z) * 0.4 + (a - 0.5) * 0.05);
	c = mix(c, vec3(0.97, 1.0, 0.97), foam * 0.85);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}
