global uniform vec3 sun_direction;
global uniform vec4 sun_color;
global uniform vec4 shade_color;

uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform float strip_top = 0.90625; // props' colour strip starts here (0 = the whole texture is the strip)
uniform vec3 bounce : source_color = vec3(0.98, 0.84, 0.82); // warm sand light, so faces with the sun behind them still read
uniform float fill = 0.62;
uniform vec3 rim_color : source_color = vec3(1.0, 0.86, 0.78);

varying vec3 world_normal;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec4 tex = texture(pigment, UV);
#ifdef CUT
	if (tex.a < 0.4) discard;
#endif
	float cell = floor(UV.x * 16.0);
	float hot = step(strip_top, UV.y) * (float(cell == 4.0) + float(cell == 13.0) + float(cell == 12.0 && strip_top > 0.0));
	vec3 n = normalize(world_normal) * (FRONT_FACING ? 1.0 : -1.0); // cloth is one sheet: light its back as a back
	float ndl = dot(n, normalize(sun_direction));
	float lit = smoothstep(0.03, 0.17, ndl);
	if (!FRONT_FACING) lit = max(lit, 0.85 * smoothstep(0.03, 0.17, -ndl)); // and let the sun glow through it
	vec3 dark = mix(shade_color.rgb, bounce, fill * (0.72 + 0.28 * n.y));
	vec3 col = tex.rgb * mix(dark, sun_color.rgb * 1.04, lit);
	col += tex.rgb * smoothstep(0.55, 0.69, ndl) * 0.07;
	float side = 1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	col += rim_color * side * side * side * 0.2 * (0.35 + 0.65 * lit);
	ALBEDO = mix(col, tex.rgb * (1.12 + 0.08 * sin(TIME * 7.0 + UV.y * 90.0)), hot);
}
