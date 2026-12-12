// Flat arena floor: soft sandstone with 1 m tiles, thin grid lines and a darker border band.
// Drawn procedurally in world space so no texture is needed. Set use_texture to blend in painted art.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 base_color : source_color = vec3(0.87, 0.76, 0.58);
uniform vec3 line_color : source_color = vec3(0.66, 0.53, 0.39);
uniform vec3 border_color : source_color = vec3(0.58, 0.45, 0.33);
uniform float tile_size = 1.0;
uniform float line_width = 0.022;
uniform float half_extent = 4.5;
uniform float border_width = 0.14;
uniform float tile_variation = 0.05;
uniform bool use_texture = false;
uniform sampler2D floor_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float texture_tiles = 1.0; // world tiles covered by one repeat of floor_texture

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (world_pos.xz + vec2(half_extent)) / tile_size;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float h = hash(cell);
	vec3 col = base_color * (1.0 + (h - 0.5) * 2.0 * tile_variation);
	if (use_texture) {
		col = texture(floor_texture, world_pos.xz / (tile_size * texture_tiles)).rgb;
	}
	// grid lines
	vec2 d = min(f, 1.0 - f) * tile_size;
	float dist = min(d.x, d.y);
	float aa = max(fwidth(dist), 0.0005);
	float line = 1.0 - smoothstep(line_width - aa, line_width + aa, dist);
	col = mix(col, line_color, line * 0.85);
	// border band at the arena edge (also colours the slab sides)
	float edge = half_extent - max(abs(world_pos.x), abs(world_pos.z));
	float b = 1.0 - smoothstep(border_width - aa * 2.0, border_width + aa * 2.0, edge);
	col = mix(col, border_color, b);
	if (world_pos.y < -0.01) {
		col = border_color * 0.8; // slab sides
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
