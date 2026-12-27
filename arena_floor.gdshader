shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 surface_tint : source_color;
uniform vec4 warm_tint : source_color;
uniform vec4 cool_tint : source_color;
uniform float visibility : hint_range(0.0, 1.0) = 1.0;
uniform float glow : hint_range(0.0, 1.5) = 0.6;
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform int room_layout = 0;
varying vec2 tile_position;

void vertex() {
	tile_position = VERTEX.xz;
}

void fragment() {
	if (visibility < 0.999) {
		float noise = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (noise >= visibility) {
			discard;
		}
	}
	vec2 p = tile_position;
	vec2 grid = vec2(p.x / 2.18 + floor(p.y / 1.43) * 0.5, p.y / 1.43);
	if (room_layout == 1) {
		grid = p / vec2(1.27, 1.95);
	} else if (room_layout == 2) {
		grid = (p.x + p.y) * vec2(0.77, 0.0) + (p.x - p.y) * vec2(0.0, 0.77);
	} else if (room_layout == 4) {
		grid = p / vec2(1.90, 2.70);
	}
	vec2 edge = 0.5 - abs(fract(grid) - 0.5);
	float edge_distance = min(edge.x, edge.y);
	float seam = smoothstep(0.006, 0.029 + min(fwidth(edge_distance), 0.025), edge_distance);
	float random_tile = surface_hash(floor(grid));
	float broad = surface_noise(p * 2.3 + random_tile * 2.4);
	float pores = surface_noise(p * 29.0) * (1.0 - smoothstep(0.010, 0.055, length(fwidth(p))));
	float strata = surface_noise(vec2(p.x + p.y * 0.5, p.y * 4.7 - p.x) + broad * 1.7);
	float veins = smoothstep(0.63, 0.86, strata);
	float radius = length(p);
	float center = exp(-dot(p, p) * 0.075);
	float ambient = exp(-length(p * vec2(0.13, 0.18)) * 0.76);
	float halo = 0.0;
	float cool = 0.0;
	if (room_layout == 0) {
		float plinth = abs(max(abs(p.x), abs(p.y)) - 5.17);
		halo = exp(-plinth * plinth * 1.8) * 0.39;
		cool = exp(-pow(abs(radius - 7.5) * 0.52, 2.0)) * 0.16;
	} else if (room_layout == 1) {
		float streak = abs(p.x + 0.49 + p.y * 0.17);
		halo = exp(-streak * streak * 15.0) * exp(-abs(p.y) * 0.38) * 0.58;
	} else if (room_layout == 2) {
		float circle = abs(radius - 1.37);
		cool = exp(-circle * circle * 145.0) * 0.23 + center * 0.28;
		halo = center * 0.18;
	} else if (room_layout == 3) {
		float side = abs(p.x - 1.85);
		cool = exp(-side * side * 0.88) * exp(-abs(p.y) * 0.23) * 0.30;
		halo = center * 0.29;
	} else {
		float aisle = 1.0 - smoothstep(0.63, 0.78, abs(p.x));
		halo = center * (0.32 + aisle * 0.14);
		cool = ambient * 0.078;
	}
	float wear = 0.0;
	float bevel = 0.0;
	if (room_layout != 0) {
		float detail_fade = 1.0 - smoothstep(0.014, 0.070, length(fwidth(p)));
		vec2 worn_axis = vec2(p.x + p.y * 0.37, p.y - p.x * 0.13);
		float tool_marks = surface_noise(worn_axis * vec2(9.0, 46.0) + random_tile * 14.0);
		wear = smoothstep(0.59, 0.83, tool_marks) * smoothstep(0.37, 0.79, broad) * detail_fade;
		bevel = (1.0 - smoothstep(0.024, 0.091, edge_distance)) * seam * (0.28 + veins * 0.38);
	}
	vec3 stone = surface_tint.rgb * (0.63 + random_tile * 0.22 + broad * 0.14 + pores * 0.09 + veins * 0.07
		+ wear * 0.15 + bevel * 0.14);
	ALBEDO = mix(stone * vec3(0.64, 0.67, 0.63), stone * 1.08, seam);
	float occlusion = mix(0.66, 1.0, seam);
	if (room_layout == 0) {
		float course = max(abs(p.x), abs(p.y));
		float band = smoothstep(7.80, 7.87, course) * (1.0 - smoothstep(8.35, 8.43, course));
		float edge_line = min(abs(7.89 - course), abs(8.32 - course));
		float brass = 1.0 - smoothstep(0.011, 0.049 + fwidth(course), edge_line);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.66 + vec3(0.018, 0.016, 0.009), band);
		ALBEDO += vec3(0.077, 0.052, 0.026) * brass;
		occlusion *= mix(0.54, 1.0, smoothstep(5.89, 6.29, course));
		occlusion *= 1.0 - smoothstep(13.69, 14.66, course) * 0.28;
	}
	NORMAL = relief_normal(VERTEX, NORMAL, relief * (seam * 0.017 + broad * 0.009 + pores * 0.0021
		+ bevel * 0.0038 - wear * 0.0016), 0.26);
	AO = occlusion;
	AO_LIGHT_AFFECT = 0.30;
	EMISSION = (warm_tint.rgb * halo + cool_tint.rgb * cool) * glow * 0.18 * mix(0.54, 1.0, seam);
	ROUGHNESS = mix(0.91, clamp(0.57 + broad * 0.23 + pores * 0.08 - veins * 0.06 + wear * 0.09 - bevel * 0.07,
		0.54, 0.90), seam);
	SPECULAR = 0.34;
}
