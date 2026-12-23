// Quickening on the weapon (D183): a soft blue shell round it, with light running from the grip to the tip.
// material_overlay of the held weapon only while Quickening lasts, so it costs nothing the rest of the time.
// Works on Low too, where nothing has an outline. Strength is the same quickening_glow the toon shader reads.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform float width = 0.030; // metres
instance uniform float dissolve : instance_index(1) = 0.0;
instance uniform float screen_door : instance_index(2) = 0.0;
instance uniform float quickening_glow : instance_index(3) = 0.0;

varying float v_along;

void vertex() {
	v_along = VERTEX.y;
	vec3 away = COLOR.r + COLOR.g + COLOR.b > 2.99 ? NORMAL : COLOR.rgb * 2.0 - 1.0; // see outline.gdshader
	NORMAL = normalize(away);
	VERTEX += NORMAL * width / max(length(MODEL_MATRIX[0].xyz), 0.000001);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float run = pow(0.5 + 0.5 * sin(v_along * 11.0 - TIME * 8.0), 4.0);
	ALBEDO = mix(vec3(0.045, 0.26, 1.0), vec3(0.55, 0.84, 1.0), run * facing);
	// thin at the shell's edge, so it fades into the air instead of ending in a line
	ALPHA = smoothstep(0.0, 0.75, facing) * (0.17 + 0.45 * run) * clamp(quickening_glow, 0.0, 1.0) * (1.0 - max(dissolve, screen_door));
}
