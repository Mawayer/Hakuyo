// Monster attack telegraph: a sector on the floor in front of the monster.
// The outline shows the danger zone at once; the inside fills from the monster
// outward as `progress` goes 0 -> 1, then flashes when the attack lands.
// Mesh: a PlaneMesh centred on the monster; UV (0.5, 0.5) = monster, -V = forward.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 fill_color : source_color = vec4(0.62, 0.22, 0.95, 0.42);
uniform vec4 edge_color : source_color = vec4(0.85, 0.35, 1.0, 0.9);
uniform vec4 flash_color : source_color = vec4(1.0, 0.85, 1.0, 0.85);
uniform float reach = 1.35;      // metres (outer radius)
uniform float half_size = 1.6;   // metres from the centre to the plane edge
uniform float arc_deg = 110.0;

instance uniform float progress : instance_index(0) = 0.0;
instance uniform float flash : instance_index(1) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;  // metres, -y = forward
	float r = length(p);
	float ang = degrees(abs(atan(p.x, -p.y)));
	float half_arc = arc_deg * 0.5;
	float aa = fwidth(r) * 1.5;
	float inside_r = 1.0 - smoothstep(reach - aa, reach, r);
	float inside_a = 1.0 - smoothstep(half_arc - 2.0, half_arc, ang);
	float inside = inside_r * inside_a;
	if (inside <= 0.001) {
		discard;
	}
	float edge_r = smoothstep(reach - 0.08 - aa, reach - 0.08, r);
	float edge_a = smoothstep(half_arc - 7.0, half_arc - 4.0, ang);
	float edge = max(edge_r, edge_a);
	float filled = 1.0 - smoothstep(progress * reach - aa, progress * reach, r);
	vec4 c = fill_color * (0.25 + 0.75 * filled);
	c = mix(c, edge_color, edge);
	c = mix(c, flash_color, clamp(flash, 0.0, 1.0));
	ALBEDO = c.rgb;
	ALPHA = c.a * inside;
}
