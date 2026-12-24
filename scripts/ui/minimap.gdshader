shader_type canvas_item;
// The round piece of the island's map under the minimap's frame. Only `at` changes as he walks.
uniform sampler2D island : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 at = vec2(0.5);
uniform vec2 span = vec2(0.2, 0.35);

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p);
	vec3 c = texture(island, at + p * span).rgb;
	c *= 1.0 - 0.4 * smoothstep(0.36, 0.5, r);
	COLOR = vec4(c, COLOR.a * (1.0 - smoothstep(0.492, 0.5, r)));
}
