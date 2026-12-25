// Oiled paper: coloured by its corners, the sun shining through it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
varying vec3 pos;
varying vec3 nrm;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float v = dot(normalize(nrm), SUN);
	vec3 c = COLOR.rgb * mix(vec3(0.78, 0.68, 0.80), vec3(1.16, 1.06, 0.95), smoothstep(-0.2, 0.7, v));
	if (!FRONT_FACING) c *= vec3(0.98, 0.84, 0.80);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}
