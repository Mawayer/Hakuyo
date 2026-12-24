// The flames of the road's lamps (scripts/world/roadside.gd): additive quads that face the camera, all in one draw.
// INSTANCE_CUSTOM.r is how far each has caught, 0 to 1. Lights show through the haze, but not for ever.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 focus = vec3(0.0, -100.0, 0.0);
uniform float reach = 42.0;
varying float lit;
varying float beat;

void vertex() {
	float size = length(MODEL_MATRIX[1].xyz);
	lit = INSTANCE_CUSTOM.r * (1.0 - smoothstep(reach * 0.7, reach * 1.15, distance(MODEL_MATRIX[3].xz, focus.xz)));
	beat = MODEL_MATRIX[3].x * 3.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	// a hand's width toward the eye, out of the lamp's own stone
	MODELVIEW_MATRIX[3].z += 0.35 * size;
	if (lit <= 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.45, 0.14) * d * d * 0.6 * lit * (0.94 + 0.06 * sin(TIME * 6.0 + beat));
}
