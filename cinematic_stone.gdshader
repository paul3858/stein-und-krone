shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.18, 0.18, 0.17, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec4 radiant : source_color = vec4(0.0);
uniform float glow : hint_range(0.0, 2.0) = 0.0;
uniform bool patterned_glass = false;
uniform bool ashlar = false;
uniform float relief : hint_range(0.0, 2.0) = 1.0;
varying vec3 surface_point;
varying vec3 surface_normal;

void vertex() {
	surface_point = VERTEX;
	surface_normal = NORMAL;
}

void fragment() {
	if (opacity < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= opacity) {
			discard;
		}
	}
	vec3 p = surface_point;
	vec2 mineral = vec2(p.x + p.z * 0.84 + p.y * 0.15, p.y + p.z * 0.41 - p.x * 0.24);
	float weathering = surface_noise(mineral * 2.7);
	float grain = surface_noise(mineral * 31.0) * (1.0 - smoothstep(0.013, 0.055, length(fwidth(mineral))));
	float vein = surface_noise(vec2(mineral.x * 2.6, mineral.y * 8.6) + weathering * 1.7);
	ALBEDO = stone_color.rgb * (0.78 + weathering * 0.29 + grain * 0.10 + vein * 0.10);
	ROUGHNESS = mix(0.70 + weathering * 0.19, 0.34 + grain * 0.22, metallic);
	METALLIC = metallic;
	EMISSION = radiant.rgb * glow * (0.94 + grain * 0.21);
	float cut = 1.0;
	if (ashlar) {
		float along = abs(surface_normal.z) >= abs(surface_normal.x) ? p.x : p.z;
		vec2 course = (vec2(along, p.y) + (weathering - 0.5) * 0.018) / vec2(1.54, 0.57);
		course.x += mod(floor(course.y), 2.0) * 0.5;
		vec2 tile = fract(course);
		vec2 edge = min(tile, 1.0 - tile);
		vec2 width = fwidth(course);
		vec2 face = smoothstep(vec2(0.012, 0.023), vec2(0.027, 0.052) + width, edge);
		cut = face.x * face.y;
		float shade = fract(sin(dot(floor(course), vec2(124.7, 37.2))) * 31415.9);
		float bevel = (1.0 - smoothstep(0.030, 0.076 + width.y, edge.y)) * cut;
		ALBEDO *= mix(0.52, 0.91 + shade * 0.19, cut) + bevel * 0.22;
		ROUGHNESS = mix(0.96, 0.83, cut);
	}
	AO = mix(0.58, 1.0, cut);
	AO_LIGHT_AFFECT = 0.23;
	float height = cut * (0.016 + weathering * 0.012 + grain * 0.0038) * mix(1.0, 0.33, metallic);
	NORMAL = relief_normal(VERTEX, NORMAL, height * relief, 0.27);
	if (patterned_glass) {
		vec2 lattice = vec2(p.x + p.y * 0.53, p.x - p.y * 0.53) * 5.2;
		vec2 joint = abs(fract(lattice + 0.5) - 0.5);
		float glass = smoothstep(0.023, 0.075, min(joint.x, joint.y));
		float tint = 0.72 + fract(sin(dot(floor(lattice + 0.5), vec2(5.3, 93.4))) * 4321.8) * 0.29;
		EMISSION *= mix(0.08, tint, glass);
		ALBEDO *= mix(0.38, 1.0, glass);
	}
}
