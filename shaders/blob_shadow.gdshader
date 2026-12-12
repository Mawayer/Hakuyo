// Soft round blob shadow on a flat quad under each actor.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 shadow_color : source_color = vec4(0.28, 0.2, 0.38, 0.42);
uniform float softness = 0.55;
instance uniform float opacity = 1.0;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = 1.0 - smoothstep(1.0 - softness, 1.0, d);
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * a * opacity;
}
