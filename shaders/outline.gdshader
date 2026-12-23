// Soft inverted-hull outline, used as next_pass of the toon material (Medium quality only).
// Pushes back-faces out along the normal by outline_width WORLD metres
// (divided by the model's scale, so imported models at any unit scale get the same width).
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.17, 0.11, 0.16, 1.0);
uniform float outline_width = 0.016;
uniform float noise_scale = 16.0;

instance uniform float screen_door : instance_index(2) = 0.0;
instance uniform float dissolve : instance_index(1) = 0.0;
instance uniform float quickening_glow : instance_index(3) = 0.0; // Quickening: the weapon's outline turns #3B8BFF and a touch wider (D183)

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
	float model_scale = length(MODEL_MATRIX[0].xyz);
	// crisp-edged props bring one shared direction per point in the vertex colour, so the line doesn't tear at
	// their hard edges (tools/gear_art/outline_normals.py), and how much of the width fits there (alpha); plain white: none stored
	vec3 away = COLOR.r + COLOR.g + COLOR.b > 2.99 ? NORMAL : COLOR.rgb * 2.0 - 1.0;
	VERTEX += normalize(away) * outline_width * COLOR.a * (1.0 + 0.15 * quickening_glow) / max(model_scale, 0.000001);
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
	if (dissolve > 0.0) {
		float n = value_noise(UV * noise_scale) * 0.65 + value_noise(UV * noise_scale * 2.7) * 0.35;
		if (n < dissolve + 0.04) {
			discard;
		}
	}
	ALBEDO = mix(outline_color.rgb, vec3(0.231, 0.545, 1.0), clamp(quickening_glow * 1.6, 0.0, 1.0));
}
