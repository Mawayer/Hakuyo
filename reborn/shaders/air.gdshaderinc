// One air for everything: the sun, the shade, the haze far off and the cloud below. Written once, used by all shaders.
const vec3 SUN = vec3(-0.647, 0.669, -0.367);
const vec3 SUNLIT = vec3(1.17, 1.04, 0.86);
const vec3 SHADE = vec3(0.50, 0.50, 0.80);
const vec3 CLOUD = vec3(0.93, 0.80, 0.90);

// the colour of the sky low down, looking along d
vec3 horizon(vec3 d) {
	float s = max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(SUN.x, 0.0, SUN.z))), 0.0);
	return mix(vec3(0.50, 0.66, 0.95), vec3(1.0, 0.76, 0.62), s * s);
}

vec3 air(vec3 c, vec3 p, vec3 eye) {
	vec3 d = p - eye;
	float far = length(d);
	float haze = 1.0 - exp(-pow(max(far - 25.0, 0.0) * 0.0036, 1.35));
	c = mix(c, horizon(d), haze * 0.86);
	float low = smoothstep(-1.5, -13.0, p.y);
	return mix(c, CLOUD * mix(vec3(0.82, 0.84, 1.0), vec3(1.0), 0.6), low * low);
}
