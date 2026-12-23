// Soft round shadows under the actors: one flat quad each, all in one draw (ground_shadow.gd).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 shadow_color : source_color = vec4(0.28, 0.2, 0.38, 0.42);
uniform float softness = 0.55;
varying flat float opacity;

void vertex() {
	opacity = INSTANCE_CUSTOM.r;
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = 1.0 - smoothstep(1.0 - softness, 1.0, d);
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * a * opacity;
}
