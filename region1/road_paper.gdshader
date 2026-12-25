// The paper of the road's stone lamps (scripts/world/roadside.gd), just outside the island's own: grey and cold while
// a lamp is out, warm once it burns. INSTANCE_CUSTOM.r is how far each has caught, 0 to 1. The opening in front of the
// hero and the haze are the same as in the island's shader (region1/scenery.gdshader).
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://region1/air.gdshaderinc"

uniform vec3 focus = vec3(0.0, -100.0, 0.0);
uniform float reach = 42.0;
varying vec3 pos;
varying vec3 norm;
varying float lit;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lit = INSTANCE_CUSTOM.r;
}

void fragment() {
	bool ots = PROJECTION_MATRIX[3][3] < 0.5;
	vec3 f = (VIEW_MATRIX * vec4(focus + vec3(0.0, 0.79, 0.0), 1.0)).xyz;
	vec2 delta = VERTEX.xy - f.xy * (ots ? VERTEX.z / f.z : 1.0);
	float hole = length(delta * vec2(1.3, 0.87));
	if (VERTEX.z > f.z + 0.38 && pos.y > focus.y + 0.04 && hole < 1.55) {
		float screen = fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)));
		if (screen >= smoothstep(0.81, 1.55, hole) * 0.98 + 0.01) {
			discard;
		}
	}
	float sun = smoothstep(-0.14, 0.5, dot(norm, SUN));
	vec3 c = mix(vec3(0.20, 0.19, 0.27), vec3(0.36, 0.32, 0.38), sun);
	c = mix(c, vec3(1.0, 0.54, 0.2) * (0.96 + 0.04 * sin(TIME * 6.0 + pos.x * 3.0)), lit);
	float d = length(pos.xz - focus.xz);
	ALBEDO = mix(c, far_tone(normalize(pos - CAMERA_POSITION_WORLD).y), mist(d, reach, ots) * (1.0 - 0.45 * lit));
}
