// Expanding impact ring / shock disc on the floor. progress 0 -> 1 over its life.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float progress : instance_index(0) = 0.0;
instance uniform vec4 tint : instance_index(1) = vec4(1.0, 0.3, 0.4, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 2.0;           // 0 centre, 1 edge
	float radius = mix(0.15, 1.0, 1.0 - pow(1.0 - progress, 3.0));
	float width = mix(0.22, 0.04, progress);
	float ring = 1.0 - smoothstep(0.0, width, abs(r - radius));
	float disc = (1.0 - smoothstep(0.0, radius, r)) * 0.25 * (1.0 - progress);
	float fade = 1.0 - smoothstep(0.5, 1.0, progress);
	ALBEDO = tint.rgb;
	ALPHA = clamp((ring + disc) * fade * tint.a, 0.0, 1.0);
}
