// Medium and High only: the game's inverted hull outline, with the net's holes left open.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform vec4 outline_color : source_color = vec4(0.17, 0.11, 0.16, 1.0);
uniform float outline_width = 0.009;

void vertex() {
	VERTEX += normalize(NORMAL) * outline_width / max(length(MODEL_MATRIX[0].xyz), 0.000001);
}

void fragment() {
	if (texture(pigment, UV).a < 0.6) discard;
	ALBEDO = outline_color.rgb;
}
