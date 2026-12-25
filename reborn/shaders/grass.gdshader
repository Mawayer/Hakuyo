// A square of tufts that goes along with the camera: each keeps its own spot in the world, so nothing has to be moved.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D height : filter_linear, repeat_disable;
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float span = 56.0;
uniform vec3 hero = vec3(0.0, -99.0, 0.0);
uniform vec3 eye = vec3(0.0);
varying vec3 tint;
varying vec3 pos;

void vertex() {
	vec2 spot = MODEL_MATRIX[3].xz;
	vec2 at = spot + floor((eye.xz - spot) / span + 0.5) * span;
	vec2 uv = at / 360.0 + 0.5;
	vec4 m = textureLod(mask, uv, 0.0);
	float h = textureLod(height, (at / 1.5 + 120.5) / 241.0, 0.0).r;
	float d = distance(at, eye.xz);
	float grow = smoothstep(span * 0.5, span * 0.34, d) * smoothstep(0.30, 0.75, m.r);
	float seed = fract(sin(dot(at, vec2(12.98, 78.2))) * 43758.5);
	grow *= 0.42 + 0.62 * seed;
	float up = VERTEX.y;
	vec3 p = mat3(MODEL_MATRIX) * VERTEX * vec3(1.0, grow, 1.0);
	p += vec3(at.x, h - 0.04, at.y);
	float t = TIME * 1.7 + at.x * 0.22 + at.y * 0.17;
	vec2 wind = vec2(sin(t) + 0.45 * sin(t * 2.3 + at.y), 0.6 * sin(t * 0.8 + at.x)) * 0.13;
	vec2 away = p.xz - hero.xz;
	float push = smoothstep(1.3, 0.2, length(away)) * smoothstep(1.6, 0.0, abs(p.y - hero.y));
	p.xz += (wind + normalize(away + 0.001) * push * 0.7) * up * grow;
	p.y -= push * 0.35 * up * grow;
	if (grow < 0.05) p = vec3(0.0, -200.0, 0.0);
	pos = p;
	vec3 l = textureLod(light, uv, 1.0).rgb;
	vec3 g = textureLod(ground, uv, 2.5).rgb;
	float tip = clamp(up / 0.62, 0.0, 1.0);
	vec3 c = g * mix(0.72, 1.28 + 0.32 * seed, tip) * mix(vec3(1.0), vec3(1.04, 1.06, 0.80), tip);
	tint = c * mix(SHADE * 1.02, SUNLIT, l.r) * mix(0.6, 1.0, l.g) + g * vec3(1.0, 0.5, 0.2) * l.b * 0.7;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	ALBEDO = air(tint, pos, CAMERA_POSITION_WORLD);
}
