// Hakuyō rarity leaves (D152): curved leaf motes, one MultiMesh, one draw call, 10 triangles a leaf.
// Each instance brings its own colour (alpha = strength) and INSTANCE_CUSTOM: speed, size, how wide it
// circles, how far it rises. Its transform is the point it rises from: his feet, or the weapon.
// Render priority 5 keeps leaves behind combat rings (10), slash arcs (20), sparks (30) and numbers (40).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float radius_min = 0.27;
uniform float radius_max = 0.43;
uniform float fade_mask = 1.0; // follows the hero's OTS screen door and death dissolve

varying float v_alpha;
varying float v_ridge;
varying float v_tip;
varying flat vec3 v_outer;

void vertex() {
	float id = float(INSTANCE_ID);
	float t = fract(TIME * INSTANCE_CUSTOM.x + id * 0.6180339887);
	// an even orbit, so leaves frame both sides
	float angle = id * 2.0943951 + t * 2.15 + 0.42 * sin(TIME * 1.05 + id * 2.1);
	float rad = mix(radius_min, radius_max, 0.5 + 0.5 * sin(t * 3.14159 + id * 1.7)) * INSTANCE_CUSTOM.z;
	float y = t * INSTANCE_CUSTOM.w + 0.04 * sin(t * 6.28318 + id * 3.1);
	vec3 pos = vec3(rad * cos(angle), y, rad * sin(angle));

	float spin = 0.45 * sin(angle + t * 4.8) + 0.38 * cos(id * 2.3);
	float flutter = 0.56 + 0.44 * abs(cos(4.8 * t + id * 2.1));
	float grow = smoothstep(0.0, 0.14, t) * (1.0 - 0.25 * smoothstep(0.78, 1.0, t));
	vec2 b = vec2(VERTEX.x * flutter, VERTEX.y) * INSTANCE_CUSTOM.y * grow;
	float cs = cos(spin);
	float sn = sin(spin);
	b = vec2(cs * b.x - sn * b.y, sn * b.x + cs * b.y);

	VERTEX = pos + transpose(mat3(MODELVIEW_MATRIX)) * vec3(b, 0.0);
	v_alpha = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.72, 1.0, t)) * COLOR.a * fade_mask;
	// never across his face: leaves fade where they would pass in front of it (he looks along -Z)
	vec3 from_feet = (MODEL_MATRIX * vec4(pos, 1.0)).xyz - NODE_POSITION_WORLD;
	vec3 ahead = -normalize(MODEL_MATRIX[2].xyz);
	float level = from_feet.y / length(MODEL_MATRIX[1].xyz);
	v_alpha *= 1.0 - smoothstep(0.38, 0.50, level) * smoothstep(-0.05, 0.05, dot(from_feet, ahead));
	v_outer = COLOR.rgb;
	v_ridge = UV.x;
	v_tip = UV.y;
}

void fragment() {
	if (v_alpha <= 0.01) {
		discard;
	}
	// a warm ink rim, the rarity's colour, a light vein down the middle
	vec3 outer = pow(v_outer, vec3(2.2));
	vec3 vein_tint = mix(outer, vec3(1.0, 0.95, 0.82), 0.78);
	vec3 body = mix(outer * 0.22, outer, smoothstep(0.06, 0.30, v_ridge));
	float vein = smoothstep(0.72, 0.98, v_ridge);
	ALBEDO = mix(body, vein_tint, clamp(vein * 0.92 + v_tip * 0.22, 0.0, 1.0));
	ALPHA = v_alpha;
}
