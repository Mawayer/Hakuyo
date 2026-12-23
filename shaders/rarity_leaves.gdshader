// Hakuyo Rarity Leaf Effect (D152) — GPU-animated MultiMeshInstance3D curved leaf motes.
// Zero per-frame CPU updates, 1 draw call, 10 triangles per leaf (60 tris for Rare/Amber).
// Render priority 5 keeps leaves cleanly behind combat rings (10), slash arcs (20), sparks (30) and numbers (40).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 color_outer : source_color = vec4(0.941, 0.604, 0.243, 1.0); // Amber #F09A3E
uniform vec4 color_vein  : source_color = vec4(1.000, 0.953, 0.784, 1.0); // Warm cream-gold vein #FFF3C8
uniform float speed = 0.34;
uniform float leaf_scale = 0.92;
uniform float opacity = 0.92;
uniform float radius_min = 0.27;
uniform float radius_max = 0.43;
uniform float height_min = 0.20;
uniform float height_span = 0.78;
uniform float time_override = -1.0; // >= 0 freezes deterministic pose for gallery/QA captures
uniform float fade_mask = 1.0;      // synced with hero OTS screen_door / death dissolve

varying float v_alpha;
varying float v_ridge;
varying float v_tip;

void vertex() {
	float id = float(INSTANCE_ID);
	float clk = (time_override >= 0.0) ? time_override : TIME;
	float t = fract(clk * speed + id * 0.6180339887);
	// Evenly distributed 360-deg orbit so leaves gracefully frame both sides of the hero
	float angle = id * 2.0943951 + t * 2.15 + 0.42 * sin(clk * 1.05 + id * 2.1);
	float rad = mix(radius_min, radius_max, 0.5 + 0.5 * sin(t * 3.14159 + id * 1.7));
	float y = height_min + t * height_span + 0.04 * sin(t * 6.28318 + id * 3.1);
	vec3 pos = vec3(rad * cos(angle), y, rad * sin(angle));

	float spin = 0.45 * sin(angle + t * 4.8) + 0.38 * cos(id * 2.3);
	float flutter = 0.56 + 0.44 * abs(cos(4.8 * t + id * 2.1));
	float grow = smoothstep(0.0, 0.14, t) * (1.0 - 0.25 * smoothstep(0.78, 1.0, t));
	vec2 b = vec2(VERTEX.x * flutter, VERTEX.y) * leaf_scale * grow;
	float cs = cos(spin);
	float sn = sin(spin);
	b = vec2(cs * b.x - sn * b.y, sn * b.x + cs * b.y);

	VERTEX = pos + transpose(mat3(MODELVIEW_MATRIX)) * vec3(b, 0.0);
	v_alpha = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.72, 1.0, t)) * opacity * fade_mask;
	v_ridge = UV.x;
	v_tip = UV.y;
}

void fragment() {
	if (v_alpha <= 0.01) {
		discard;
	}
	// Painterly Hakuyo leaf: crisp warm-ink rim at outer margin, rich rarity body, luminous central vein
	vec3 edge_tint = color_outer.rgb * 0.48;
	vec3 body = mix(edge_tint, color_outer.rgb, smoothstep(0.04, 0.26, v_ridge));
	float vein = smoothstep(0.72, 0.98, v_ridge);
	vec3 col = mix(body, color_vein.rgb, clamp(vein * 0.92 + v_tip * 0.22, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = v_alpha;
}
