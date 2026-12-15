// Crescent slash trail. UV.x runs along the swing (0 = start, 1 = end),
// UV.y across the ribbon (0 = inner edge, 1 = outer edge).
// progress (0..1) sweeps a bright head along the arc with a fading tail.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.98, 1.0);
uniform float tail_length = 0.75;
uniform float glow_strength = 0.75;

instance uniform float progress : instance_index(0) = 0.0;
instance uniform vec4 tint : instance_index(1) = vec4(0.95, 0.15, 0.25, 1.0);

instance uniform float traveling : instance_index(2) = 0.0;

void fragment() {
	float head = progress * 1.35;
	float a = UV.x;
	float vis = smoothstep(head - tail_length, head, a) * (1.0 - smoothstep(head, head + 0.05, a));
	float fade = 1.0 - smoothstep(0.55, 1.0, progress);
	// The thrown cut is a complete crescent from release, with two tapered tips.
	if (traveling > 0.5) {
		vis = smoothstep(0.0, 0.24, min(a, 1.0 - a));
		fade = 1.0 - smoothstep(0.75, 1.0, progress);
	}
	float across = UV.y;
	float core = smoothstep(0.45, 0.8, across) * (1.0 - smoothstep(0.86, 1.0, across));
	float glow = sin(across * PI);
	vec3 col = mix(tint.rgb, core_color.rgb, core * 0.9);
	ALBEDO = col;
	ALPHA = clamp((glow * glow_strength + core) * vis * fade, 0.0, 1.0) * tint.a;
}
