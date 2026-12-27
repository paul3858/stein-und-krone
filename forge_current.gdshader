shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform float opacity = 1.0;
uniform float glow = 0.5;
uniform float flow_time = 0.0;
uniform float heat = 1.0;
uniform vec4 hot : source_color = vec4(1.0, 0.23, 0.04, 1.0);
varying vec3 p;

vec2 cell_seed(vec2 cell) {
	return vec2(surface_hash(cell), surface_hash(cell + vec2(13.71, 41.52)));
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	float reveal = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (reveal >= opacity) { discard; }
	vec2 q = vec2(p.x + p.y * 0.62, p.z + p.y * 0.95) * vec2(2.42, 3.6);
	vec2 convection = vec2(surface_noise(q * 0.48 - flow_time * vec2(0.0, 0.20)),
		surface_noise(q * 0.66 - vec2(7.7, flow_time * 0.13)));
	vec2 bent = q + convection * 0.48 - vec2(0.0, flow_time * 0.12);
	vec2 cell = floor(bent);
	vec2 local = fract(bent);
	float near = 8.0;
	float next = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 seed = 0.22 + cell_seed(cell + neighbor) * 0.56;
			vec2 to_seed = neighbor + seed - local;
			float d = dot(to_seed, to_seed);
			next = min(next, max(d, near));
			near = min(near, d);
		}
	}
	float crust = next - near;
	float fine = surface_noise(q * 10.1);
	float broad = surface_noise(q * 1.75);
	float lip = mix(0.091, 0.19, heat);
	float edge = 1.0 - smoothstep(0.025, lip + fine * 0.054, crust);
	float core = 1.0 - smoothstep(0.0, 0.052 + fine * 0.088, crust);
	float vents = smoothstep(0.22, 0.82, broad * 0.76 + convection.y * 0.46);
	float bleed = (0.21 + convection.x * 0.37 + fine * 0.21) * mix(vents, 1.0, heat);
	vec3 cooled = vec3(0.048, 0.025, 0.021) * (0.69 + broad * 0.64);
	vec3 melted = mix(hot.rgb, vec3(1.0, 0.61, 0.25), core * 0.71);
	ALBEDO = mix(cooled, melted * 0.40 * heat, edge);
	ROUGHNESS = mix(0.90, 0.28, edge * 0.78);
	EMISSION = melted * (edge * 0.53 + core * 0.82) * bleed * (0.46 + glow * 1.34) * heat;
	NORMAL = relief_normal(VERTEX, NORMAL, (broad * 0.009 - edge * 0.015 + fine * 0.003), 0.31);
}

