// The sea of cloud the isles stand in.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float storm = 0.0;
varying vec3 pos;
varying float lift;

float deep(vec2 p) {
	return textureLod(noise, p * 0.0032 + TIME * 0.0009, 0.0).r * 1.25 + textureLod(noise, p * 0.0105 - TIME * 0.0013, 0.0).g * 0.75;
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lift = deep(pos.xz);
	pos.y += (lift - 1.0) * 17.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}

void fragment() {
	float e = 14.0;
	float a = deep(pos.xz), b = deep(pos.xz + vec2(e, 0.0)), c = deep(pos.xz + vec2(0.0, e));
	vec3 n = normalize(vec3((a - b) * 17.0 / e, 1.0, (a - c) * 17.0 / e));
	float v = clamp(dot(n, SUN) * 1.1 + 0.08, 0.0, 1.0);
	vec3 col = mix(vec3(0.71, 0.69, 0.92), vec3(1.05, 0.93, 0.91), smoothstep(0.15, 1.0, v));
	col = mix(col, vec3(1.12, 1.0, 0.92), smoothstep(1.15, 1.5, a) * 0.6);
	vec3 d = pos - CAMERA_POSITION_WORLD;
	float far = length(d);
	col = mix(col, mix(CLOUD, horizon(d), 0.5), smoothstep(120.0, 620.0, far));
	col = mix(col, col * vec3(0.55, 0.32, 0.45), storm);
	ALBEDO = col;
}
