// The ground: the painted picture from above, cut rock where it is steep, light baked by tools/bake_world.py.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D light : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
varying vec3 nrm;

void vertex() {
	pos = VERTEX;
	nrm = NORMAL;
}

void fragment() {
	vec2 uv = pos.xz / 360.0 + 0.5;
	vec3 n = normalize(nrm);
	vec3 l = texture(light, uv).rgb;
	vec3 fine = texture(noise, pos.xz * 0.21).rgb;
	vec3 wide = texture(noise, pos.xz * 0.034).rgb;
	vec3 top = texture(ground, uv).rgb * (0.80 + 0.26 * fine.g + 0.18 * wide.r);
	float steep = smoothstep(0.80, 0.66, n.y + (wide.g - 0.5) * 0.26);
	float side = abs(n.x) > abs(n.z) ? pos.z : pos.x;
	vec3 r1 = texture(noise, vec2(side * 0.055, pos.y * 0.10)).rgb;
	vec3 r2 = texture(noise, vec2(side * 0.21, pos.y * 0.030 + 0.3)).rgb;
	float bed = sin(pos.y * 1.35 + r1.r * 7.0 + r2.g * 2.0);
	vec3 rock = mix(vec3(0.16, 0.13, 0.27), vec3(0.50, 0.42, 0.52), clamp(0.42 + 0.30 * bed + 0.7 * (r1.g - 0.5) + 0.35 * (r2.r - 0.5), 0.0, 1.0));
	rock = mix(rock, vec3(0.62, 0.50, 0.50), smoothstep(0.86, 1.0, bed) * 0.55);
	vec3 base = mix(top, rock, steep);
	float v = dot(n, SUN);
	float sun = smoothstep(0.02, 0.40, v) * l.r;
	vec3 c = base * mix(SHADE * (0.80 + 0.28 * n.y), SUNLIT, sun) * mix(0.52, 1.0, l.g);
	c += base * vec3(1.0, 0.52, 0.20) * l.b * (1.15 - 0.55 * sun);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}
