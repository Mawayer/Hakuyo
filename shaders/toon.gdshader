// Painted-style toon shading for characters and props.
// Light comes from global shader uniforms (sun_direction, sun_color, shade_color)
// instead of the engine's realistic lighting: lit side = albedo * warm sun,
// shadow side = albedo * cool violet, separated by a soft band.
// Per-instance: flash (hit white flash), dissolve (death dissolve).
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

global uniform vec3 sun_direction;
global uniform vec4 sun_color;
global uniform vec4 shade_color;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float band_threshold = 0.1;
uniform float band_softness = 0.07;
uniform float highlight_threshold = 0.62;
uniform float highlight_strength = 0.07;
uniform vec4 rim_color : source_color = vec4(1.0, 0.88, 0.95, 1.0);
uniform float rim_power = 3.0;
uniform float rim_strength = 0.22;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 dissolve_edge_color : source_color = vec4(1.0, 0.3, 0.75, 1.0);
uniform float dissolve_edge_width = 0.08;
uniform float noise_scale = 16.0;

instance uniform float flash : instance_index(0) = 0.0;
instance uniform float screen_door : instance_index(2) = 0.0;
instance uniform float dissolve : instance_index(1) = 0.0;
instance uniform float quickening_glow : instance_index(3) = 0.0; // Quickening: #3B8BFF from the edges in, on the weapon only (D183)

varying vec3 world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (screen_door > 0.0) {
		vec2 p = mod(floor(FRAGCOORD.xy), 4.0);
		vec2 lo = mod(p, 2.0);
		vec2 hi = floor(p * 0.5);
		float b0 = mod(lo.x + lo.y, 2.0) * 2.0 + lo.y;
		float b1 = mod(hi.x + hi.y, 2.0) * 2.0 + hi.y;
		float threshold = (b0 * 4.0 + b1 + 0.5) / 16.0;
		if (threshold < screen_door) discard;
	}
	vec3 base = (texture(albedo_texture, UV) * albedo_color).rgb;
	float ndl = dot(normalize(world_normal), normalize(sun_direction));
	float lit = smoothstep(band_threshold - band_softness, band_threshold + band_softness, ndl);
	float hi = smoothstep(highlight_threshold - band_softness, highlight_threshold + band_softness, ndl);
	vec3 col = base * mix(shade_color.rgb, sun_color.rgb, lit);
	col += base * hi * highlight_strength;
	float side = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(side, rim_power) * rim_strength;
	col += rim_color.rgb * rim * (0.35 + 0.65 * lit);
	if (quickening_glow > 0.0) {
		// before the flash, so a hit still reads white on top
		float q_rim = pow(side, 1.7) * 1.1 + 0.13;
		col = mix(col, col * vec3(0.84, 0.95, 1.15) + vec3(0.231, 0.545, 1.0) * q_rim, clamp(quickening_glow, 0.0, 1.0));
	}
	if (flash > 0.0) {
		// lit up, not painted over: white from the edges in, so the face and the pose still read
		// (light clothes stay under white, or they would lose their folds)
		vec3 bright = min(base * 1.4 + flash_color.rgb * mix(0.12, 0.34, lit), vec3(0.86));
		col = mix(col, mix(bright, flash_color.rgb, clamp(side * 1.4, 0.0, 1.0)), clamp(flash, 0.0, 1.0));
	}
	if (dissolve > 0.0) {
		float n = value_noise(UV * noise_scale) * 0.65 + value_noise(UV * noise_scale * 2.7) * 0.35;
		if (n < dissolve) {
			discard;
		}
		float edge = 1.0 - smoothstep(0.0, dissolve_edge_width, n - dissolve);
		col = mix(col, dissolve_edge_color.rgb * 1.8, edge);
	}
	ALBEDO = col;
}
