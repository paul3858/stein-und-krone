shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform float opacity = 1.0;
uniform float glow = 0.6;
uniform bool window = false;
uniform vec4 tint : source_color = vec4(0.50, 0.66, 0.74, 1.0);
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (threshold >= opacity) { discard; }
	vec3 a = abs(local_normal);
	vec2 p = (a.y > max(a.x, a.z)) ? local_point.xz : vec2(a.z > a.x ? local_point.x : local_point.z, local_point.y);
	float moisture = surface_noise(p * 1.43) * 0.68 + surface_noise(p * vec2(8.7, 0.66)) * 0.32;
	float scale = length(fwidth(p));
	float condensation = surface_noise(p * 56.0) * (1.0 - smoothstep(0.008, 0.045, scale));
	vec2 tile = p / vec2(1.73, 1.09);
	vec2 rim = abs(fract(tile) - 0.5);
	float rim_frost = smoothstep(0.25, 0.51, max(rim.x, rim.y) + (moisture - 0.5) * 0.30);
	float wisps = surface_noise(vec2(p.x * 17.8, p.y * 1.9) + moisture * 1.22);
	float crystallization = smoothstep(0.36, 0.86, moisture * 0.67 + wisps * 0.24 + condensation * 0.19 + rim_frost * 0.20);
	float silhouettes = 1.0;
	if (window) {
		float stem = surface_noise(vec2(p.x * 1.9 + p.y * 0.08, p.y * 0.12));
		float soft_snow = smoothstep(-1.32, 0.80, p.y + moisture * 1.9);
		silhouettes = mix(0.95 - soft_snow * 0.35, 1.13, smoothstep(0.27, 0.70, stem));
		vec2 trail = vec2(p.x * 0.93, (p.y + 2.8) * 0.53);
		float row = floor(trail.x + 0.36);
		float tree = abs(fract(trail.x + 0.36) - (0.46 + surface_hash(vec2(row, 2.5)) * 0.19));
		float reach = (1.0 - smoothstep(0.0, 1.9, trail.y)) * (0.19 + surface_hash(vec2(row, 8.3)) * 0.17);
		float needles = pow(max(0.0, sin(trail.y * 14.5 + tree * 14.0 + row * 0.37)), 1.6);
		float canopy = (1.0 - smoothstep(reach * 0.46, reach + 0.052, tree)) * (0.53 + needles * 0.47);
		silhouettes *= 1.0 - canopy * (0.43 - crystallization * 0.24);
	}
	vec3 frost = tint.rgb * 0.6 + vec3(0.20, 0.28, 0.33);
	ALBEDO = mix(tint.rgb * (0.66 + moisture * 0.30) * silhouettes, frost, crystallization * 0.64);
	ROUGHNESS = mix(0.35, 0.88, crystallization);
	METALLIC = 0.09;
	SPECULAR = 0.52;
	NORMAL = relief_normal(VERTEX, NORMAL, condensation * 0.002 + crystallization * 0.012, 0.28);
	EMISSION = tint.rgb * glow * (window ? 0.19 * silhouettes : 0.04);
}

