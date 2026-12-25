// The dome: a deep blue morning, a warm sun low in the north-west, painted clouds that drift.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float storm = 0.0; // the Bell Warden wakes: the sky turns
varying vec3 dir;

void vertex() {
	dir = VERTEX;
	vec4 p = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION = p;
}

void fragment() {
	vec3 d = normalize(dir);
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon(d), vec3(0.16, 0.38, 0.86), pow(smoothstep(-0.02, 0.62, d.y), 0.62));
	c = mix(c, vec3(0.05, 0.16, 0.55), smoothstep(0.45, 1.0, d.y));
	float s = max(dot(d, SUN), 0.0);
	c += vec3(1.0, 0.62, 0.32) * (pow(s, 7.0) * 0.36 + pow(s, 48.0) * 0.55);
	// two sheets of cloud
	if (d.y > 0.015) {
		vec2 q = d.xz / (d.y + 0.17);
		float a = texture(noise, q * 0.085 + TIME * 0.0011).r;
		float b = texture(noise, q * 0.24 - TIME * 0.0017).g;
		float k = a * 0.72 + b * 0.36;
		float edge = smoothstep(0.56, 0.72, k) * smoothstep(0.02, 0.16, d.y);
		float body = smoothstep(0.60, 0.90, k + 0.13 * texture(noise, q * 0.24 + SUN.xz * 0.05 - TIME * 0.0017).g);
		vec3 lit = mix(vec3(1.08, 0.98, 0.98), vec3(1.25, 1.0, 0.80), pow(s, 2.0));
		c = mix(c, mix(lit, vec3(0.62, 0.62, 0.86), body * 0.75), edge * 0.88);
	}
	c += vec3(1.8, 1.45, 1.0) * smoothstep(0.9983, 0.9992, s);
	c = mix(c, mix(CLOUD, horizon(d), 0.5), smoothstep(0.03, -0.06, d.y));
	vec3 dark = mix(vec3(0.33, 0.08, 0.20), vec3(0.08, 0.05, 0.20), smoothstep(-0.05, 0.6, d.y));
	c = mix(c, dark + c * 0.20, storm);
	ALBEDO = c;
}
