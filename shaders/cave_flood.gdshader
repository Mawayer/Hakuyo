shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The sea over the Drowned Causeway's low path. UV.x runs from the rock (0) to the middle of the room (1).
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform vec2 size = vec2(3.0, 24.0);

float h(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(p), h(p + vec2(1, 0)), f.x), mix(h(p + vec2(0, 1)), h(p + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * size;
	float shore = wet * size.x * 1.02 - p.x + (soft(vec2(p.y * 0.8, TIME * 0.7)) - 0.5) * 0.45;
	float ends = min(p.y, size.y - p.y);
	float ripple = soft(vec2(p.x * 1.4 + TIME * 0.5, p.y * 2.6 - TIME * 0.9));
	vec3 sea = mix(vec3(0.05, 0.27, 0.36), vec3(0.16, 0.55, 0.60), ripple);
	sea = mix(sea, vec3(0.62, 0.92, 0.90), smoothstep(0.80, 0.90, ripple) * 0.7);
	float foam = 1.0 - smoothstep(0.05, 0.22, shore);
	ALBEDO = mix(sea, vec3(0.90, 0.98, 0.95), foam);
	ALPHA = step(0.0, shore) * mix(0.74, 0.95, foam) * smoothstep(0.0, 0.25, ends) * smoothstep(0.0, 0.12, wet);
}
