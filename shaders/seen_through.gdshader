// An enemy winding up behind the hero, over the shoulder (D197): a faint fill of his shape, then (the next pass,
// `grow` wider) his outline, drawn only on the hero's own pixels and only where he stands behind them. Never
// through a wall. The hero's pixels carry stencil 1 (Game.hero_toon_shader); each one drawn on goes to 0, so the
// fill covers a pixel once and leaves the outline just the rim around it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_test_inverted, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_less, 0;

uniform vec4 color : source_color = vec4(0.85, 0.35, 1.0, 1.0);
uniform float grow = 0.0; // metres

void vertex() {
	VERTEX += NORMAL * grow / max(length(MODEL_MATRIX[0].xyz), 0.000001);
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
