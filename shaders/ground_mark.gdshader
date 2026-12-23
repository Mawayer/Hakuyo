// What an explosive skill leaves on the ground: it opens outward, glows, cools to `cold` and fades.
// The mesh is built once; only `age` changes. UV.x is each point's share of the reach.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix, skip_vertex_transform;

uniform float age = 0.0;
uniform float life = 1.5;
uniform vec3 cold : source_color = vec3(0.2, 0.12, 0.08);

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a little toward the lens, so uneven ground doesn't swallow it
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		VERTEX.z += 0.1;
	} else {
		VERTEX *= 1.0 - 0.1 / max(-VERTEX.z, 0.5);
	}
}

void fragment() {
	float opened = smoothstep(0.0, 0.05, age / 0.16 - UV.x + 0.05);
	float heat = exp(-3.2 * age);
	ALBEDO = mix(cold, COLOR.rgb, heat);
	ALPHA = COLOR.a * opened * (1.0 - smoothstep(0.55 * life, life, age));
}
