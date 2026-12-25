// Everything built or carved. One picture of painted tiles; what glows (paper, lamps) keeps its own light.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform float glow = 1.0;
varying vec3 pos;
varying vec3 nrm;
varying float tone;
varying float low;
varying vec3 baked;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = COLOR.r * 1.25;
	low = clamp(VERTEX.y * 0.9 + 0.35, 0.0, 1.0);
	baked = textureLod(light, MODEL_MATRIX[3].xz / 360.0 + 0.5, 1.0).rgb;
}

void fragment() {
	if (in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	vec3 base = texture(atlas, UV).rgb;
	vec3 n = normalize(nrm) * (FRONT_FACING ? 1.0 : -1.0);
	float v = dot(n, SUN);
	float sun = smoothstep(-0.02, 0.32, v) * mix(baked.r, 1.0, clamp((pos.y - 2.0) * 0.0 + 0.45, 0.0, 1.0));
	vec3 c = base * tone * mix(SHADE * (0.92 + 0.24 * n.y), SUNLIT, sun) * mix(0.62, 1.0, low);
	c += base * smoothstep(0.75, 0.95, v) * 0.10;
	c += base * vec3(1.0, 0.5, 0.2) * baked.b * 0.45 * (1.0 - low * 0.5);
	// lit paper on the sheets: Joinery 9 and 11, Festival 15, Salvage 12
	vec2 cell = floor(UV * 8.0);
	float lit = float(cell.y == 2.0 && (cell.x == 1.0 || cell.x == 3.0)) + float(cell.y == 3.0 && cell.x == 7.0) + float(cell.y == 7.0 && cell.x == 0.0);
	c = mix(c, base * vec3(1.42, 1.12, 0.86) * glow, lit);
	// crystal (Shore 14)
	float glass = float(cell.x == 6.0 && cell.y == 7.0);
	c = mix(c, mix(vec3(0.75, 0.10, 0.35), vec3(1.9, 0.62, 0.75), clamp(0.4 + 0.6 * n.y, 0.0, 1.0)) * (0.85 + 0.25 * sin(TIME * 2.0 + pos.x)), glass);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}
