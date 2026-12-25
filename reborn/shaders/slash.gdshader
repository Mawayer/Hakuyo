// A crescent of light behind a blade: it runs along its arc, hot at the front, torn at the tail.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 0.3, 2.4, 0.5); // born, lasts, arc, thickness
varying float k;
varying float u;
varying float w;
void vertex() {
	u = UV.x;
	w = UV.y;
	k = clamp((now - how.x) / how.y, 0.0, 1.0);
	float a = (u - 0.5) * how.z;
	float e = abs(u * 2.0 - 1.0);
	float r = mix(1.0 - how.w * (1.0 - e * e * e), 1.0, w) * mix(0.86, 1.06, k);
	VERTEX = vec3(sin(a) * r, 0.0, -cos(a) * r);
}
void fragment() {
	float head = k * 1.75;
	float back = head - u;
	float on = smoothstep(0.0, 0.05, back) * (1.0 - smoothstep(0.42, 0.95, back));
	float n = texture(noise, vec2(u * 1.1 - k * 0.6, w * 0.42 + how.x)).r;
	float body = smoothstep(0.0, 0.55, w) * (1.0 - smoothstep(0.93, 1.0, w));
	float a = on * body * smoothstep(0.18, 0.62, n + w * 0.62 - k * 0.42);
	float hot = smoothstep(0.55, 1.0, w) * smoothstep(0.5, 0.0, back);
	a = clamp(a * 1.35, 0.0, 1.0) * col.a;
	// daylight: the body covers what is behind it in a deep shade, only the edge is white
	vec3 c = mix(col.rgb * col.rgb * 1.05, col.rgb * 1.1, smoothstep(0.25, 0.85, w));
	ALBEDO = mix(c, vec3(1.25), clamp(hot * 0.8 + 0.75 * smoothstep(0.84, 0.96, w), 0.0, 1.0)) * a;
	ALPHA = a * 0.94;
}
