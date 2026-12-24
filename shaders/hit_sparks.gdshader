// Hit sparks, glints, dust and floor light, all in one MultiMesh and one draw call (scripts/core/hit_sparks.gd).
// Each instance is written once, when it starts; its flight is worked out here from `now`.
// Its transform holds: x = velocity, y = (half width, half length, life), z = (start, kind, gravity), origin = where from.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha, skip_vertex_transform;

const float DRAG = 7.0;
const float SHARD = 0.0;
const float STAR = 1.0;
const float DUST = 2.0;
const float GLOW = 3.0;

uniform float now = 0.0;

varying vec2 q;
varying flat float kind;
varying flat float u;

void vertex() {
	vec3 velocity = MODEL_MATRIX[0].xyz;
	vec3 size = MODEL_MATRIX[1].xyz;
	vec3 how = MODEL_MATRIX[2].xyz;
	float age = now - how.x;
	u = age / max(size.z, 0.001);
	kind = floor(how.y);
	q = VERTEX.xy;
	vec3 at = MODEL_MATRIX[3].xyz + velocity * (1.0 - exp(-DRAG * age)) / DRAG - vec3(0.0, 0.5 * how.z * age * age, 0.0);
	vec2 along = vec2(0.0, 1.0);
	vec2 dim = size.xy;
	if (kind == SHARD) {  // points the way it flies on screen
		vec2 v = (VIEW_MATRIX * vec4(velocity * exp(-DRAG * age) - vec3(0.0, how.z * age, 0.0), 0.0)).xy;
		float speed = length(v);
		along = speed > 0.001 ? v / speed : along;
		dim *= vec2(1.0, 0.45 + min(speed * 0.35, 1.0)) * (1.0 - u * u);
	} else if (kind == STAR) {
		dim *= 1.0 - 0.55 * u;
	} else if (kind == DUST) {
		dim *= 0.55 + 0.9 * sqrt(max(u, 0.0));
	} else {  // lies on the floor
		at += vec3(q.x * dim.x, 0.0, q.y * dim.y);
		dim = vec2(0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	VERTEX.xy += q.x * dim.x * vec2(along.y, -along.x) + q.y * dim.y * along;
	// "in front" ones are drawn as if they were nearer the lens, so the body they hit doesn't hide them
	float nearer = fract(how.y) > 0.25 ? 0.6 : 0.06;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		VERTEX.z += nearer;
	} else {
		VERTEX *= 1.0 - nearer / max(-VERTEX.z, nearer * 2.0);
	}
	if (u < 0.0 || u >= 1.0) {
		VERTEX = vec3(0.0);  // over: all four corners in one point
	}
}

// One pair of the glint's rays: |across| shrinks to nothing at the end of |along|.
float ray(float across, float along, float width) {
	return 1.0 - smoothstep(0.0, 1.0, abs(across) / max(width * (1.0 - abs(along)), 0.0001));
}

// What the renderer makes of a faint colour: its way to linear and back takes the faintest to black.
float shown(float x) {
	float linear = x * (x * (x * 0.305306 + 0.682171) + 0.012523);
	return max(1.055 * pow(linear, 0.416667) - 0.055, 0.0);
}

void fragment() {
	float left = 1.0 - u;
	float r = length(q);
	float cover;   // how much light it gives
	float solid;   // how much of what is behind it hides (0 = pure light)
	vec3 tint = COLOR.rgb;
	if (kind == SHARD) {
		float d = abs(q.x) + abs(q.y);
		cover = (1.0 - smoothstep(0.7, 1.0, d)) * min(left * 2.0, 1.0);
		tint = mix(tint, vec3(1.0), 0.75 * (1.0 - smoothstep(0.0, 0.6, d)));
		solid = 0.85;
	} else if (kind == STAR) {
		float rays = max(ray(q.x, q.y, 0.13), ray(q.y, q.x, 0.13));
		float halo = pow(max(0.0, 1.0 - r * r), 3.0);
		cover = clamp(rays + 0.5 * halo, 0.0, 1.0) * min(left * 1.6, 1.0);
		tint = mix(tint, vec3(1.0), clamp(rays * 0.8 + pow(halo, 6.0), 0.0, 1.0));
		solid = 0.55;
	} else if (kind == DUST) {
		cover = pow(max(0.0, 1.0 - r * r), 1.5) * left * left;
		solid = 1.0;
	} else {
		cover = pow(max(0.0, 1.0 - r), 2.0) * left * left;
		solid = 0.0;
	}
	cover *= COLOR.a;
	ALBEDO = tint * cover;
	if (kind == DUST) {  // hide only as much as the colour that reaches the screen, or the thin rim is a dark ring
		float grey = dot(tint, vec3(1.0 / 3.0));
		cover = shown(grey * cover) / max(grey, 0.01);
	}
	ALPHA = cover * solid;
}
