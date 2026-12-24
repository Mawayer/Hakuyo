// The strokes of a skill effect (Astra pack 20): vertex colours, and soft round glows where UV is set.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

void fragment() {
	float a = COLOR.a;
	if (UV.x > 0.5) {  // a glow: UV runs from 1 to 3 across it (see EffectBrush.glow)
		vec2 q = UV - 2.0;
		a *= pow(max(0.0, 1.0 - dot(q, q)), 3.0);
	}
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
