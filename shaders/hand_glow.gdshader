shader_type spatial;
// The light in a striking hand: a soft core and a halo that always face the camera. Pulled a
// little toward the viewer, so the hood never hides the warning.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 halo : source_color = vec3(0.62, 0.26, 1.0);
uniform vec3 core : source_color = vec3(1.0, 0.9, 1.0);
instance uniform float power = 0.0; // 0 dark, 1 fully charged

void vertex() {
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	at.z += 0.35;
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), at);
	VERTEX *= 0.35 + 0.65 * power;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float soft = pow(max(1.0 - r, 0.0), 1.5);
	float hot = smoothstep(0.28, 0.1, r);
	// mixed, not added: added light turns pale on the bright floor
	ALBEDO = mix(halo, core, hot * power); // a weak light is violet, never grey
	ALPHA = clamp(soft * 1.2 + hot, 0.0, 1.0) * smoothstep(0.0, 0.4, power);
}
