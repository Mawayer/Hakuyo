// One air for everything: the sun, the shade, the haze far off and the cloud below. Written once, used by all shaders.
const vec3 SUN = vec3(-0.647, 0.669, -0.367);
const vec3 SUNLIT = vec3(1.17, 1.04, 0.86);
const vec3 SHADE = vec3(0.50, 0.50, 0.80);
const vec3 CLOUD = vec3(0.93, 0.80, 0.90);

global uniform float storm_now;
global uniform vec3 hero_at;

// What stands between the eye and the hero, or right before the lens, thins out. True: leave this dot away.
bool in_the_way(vec3 p, vec3 eye, vec2 dot_at) {
	vec3 h = hero_at - eye;
	vec3 d = p - eye;
	float far = dot(d, d);
	float v = smoothstep(4.0, 1.6, sqrt(far));
	float l = length(h);
	if (l < 30.0) {
		h /= l;
		float t = dot(d, h);
		float r = sqrt(max(far - t * t, 0.0));
		v = max(v, step(0.0, t) * smoothstep(l - 0.6, l - 2.2, t) * smoothstep(2.3, 1.1, r));
	}
	if (v < 0.02) return false;
	vec2 q = mod(floor(dot_at), 4.0);
	return fract((q.x * 4.0 + q.y * 7.0 + q.x * q.y * 3.0) / 16.0) < v * 0.94;
}

// the colour of the sky low down, looking along d
vec3 horizon(vec3 d) {
	float s = max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(SUN.x, 0.0, SUN.z))), 0.0);
	return mix(vec3(0.50, 0.66, 0.95), vec3(1.0, 0.76, 0.62), s * s);
}

vec3 air(vec3 c, vec3 p, vec3 eye) {
	c *= mix(vec3(1.0), vec3(0.66, 0.50, 0.78), storm_now);
	vec3 d = p - eye;
	float far = length(d);
	float haze = 1.0 - exp(-pow(max(far - 25.0, 0.0) * 0.0036, 1.35));
	c = mix(c, mix(horizon(d), vec3(0.40, 0.16, 0.36), storm_now), haze * 0.86);
	float low = smoothstep(-1.5, -13.0, p.y);
	return mix(c, mix(CLOUD, vec3(0.42, 0.24, 0.44), storm_now) * mix(vec3(0.82, 0.84, 1.0), vec3(1.0), 0.6), low * low);
}
