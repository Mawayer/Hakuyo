// Soft vertical background gradient on a quad attached far behind the camera.
// Uses screen position so it fills the view regardless of quad size.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 top_color : source_color = vec3(0.80, 0.76, 0.92);
uniform vec3 bottom_color : source_color = vec3(0.84, 0.89, 0.96);
uniform bool use_texture = false;
uniform sampler2D backdrop_texture : source_color, filter_linear;

void fragment() {
	vec3 col = mix(top_color, bottom_color, SCREEN_UV.y);
	if (use_texture) {
		col = texture(backdrop_texture, SCREEN_UV).rgb;
	}
	ALBEDO = col;
}
