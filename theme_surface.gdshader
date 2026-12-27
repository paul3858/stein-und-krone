shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 tint : source_color;
uniform vec4 accent : source_color;
uniform float metalness = 0.0;
uniform float roughness = 0.55;
uniform float detail = 15.0;
uniform float depth = 0.014;
uniform float heat = 0.0;
uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
uniform float fracture : hint_range(0.0, 1.0) = 0.0;
uniform float finish_shift : hint_range(0.0, 1.0) = 0.0;
uniform float casting : hint_range(0.0, 1.0) = 0.0;
uniform int craft = 0;

uniform int motif = 0;
uniform bool planar = false;
varying vec3 place;

void vertex() {
	place = planar ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
}

void fragment() {
	if (scene_visibility < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= scene_visibility) { discard; }
	}
	vec2 p = (planar ? place.xz : vec2(place.x + place.z * 0.79, place.y)) * detail;
	float footprint = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.20, 1.32, footprint);
	float coarse = surface_noise(p * 0.18);
	float grain = surface_noise(p * 1.84) * fine;
	float stream = sin(p.x * 7.64 + surface_noise(vec2(p.x * 0.43, p.y * 0.21)) * 1.69) * fine;
	float edge = 0.0;
	float height = (coarse - 0.5) * 0.42 + grain * 0.15;
	vec3 color = tint.rgb * (0.84 + coarse * 0.26 + grain * 0.14);
	if (craft == 0) {
		float seam = sin(p.y * 1.18 + p.x * 0.40 + coarse * 3.4);
		edge = smoothstep(0.967, 0.996, seam) * smoothstep(0.49, 0.72, coarse);
		color *= 1.0 - 0.19 * (coarse + grain) * (1.0 - metalness);
		height -= edge * 0.19;
	} else if (craft == 1) {
		float frosting = smoothstep(0.46, 0.88, coarse + grain * 0.24);
		color = mix(color, color * 0.78 + accent.rgb * 0.22, frosting * (planar ? 0.19 : 0.50));
		height *= planar ? 0.22 : 0.52;
		edge = frosting * smoothstep(0.50, 0.82, grain) * (planar ? 0.32 : 1.0);
	} else {
		color *= 0.92 + stream * 0.035 + coarse * 0.13;
		color = mix(color, color * vec3(0.55, 0.66, 0.54), smoothstep(0.40, 0.90, coarse) * 0.22);
		height = grain * 0.11 + stream * 0.07;
	}
	float crack = 0.0;
	if (fracture > 0.001) {
		vec2 break_area = planar ? place.xz : vec2(place.x + place.z * 0.61, place.y);
		vec2 cell = break_area * 3.8;
		float vein = abs(sin(cell.x * 2.4 + cell.y * 1.8 + surface_noise(cell * 1.26) * 2.4));
		crack = (1.0 - smoothstep(0.014 + fracture * 0.068, 0.17, vein))
			* smoothstep(0.39, 0.73, fracture + surface_noise(cell * 0.40) * 0.43);
		if (craft == 1) {
			vec2 fracture_center = break_area + vec2(0.06, -0.27);
			float spoke = abs(sin(atan(fracture_center.y, fracture_center.x) * 4.0
				+ surface_noise(cell * 2.1) * 0.44));
			float radial = (1.0 - smoothstep(0.045, 0.19, spoke))
				* (1.0 - smoothstep(fracture * 0.35, fracture * 0.35 + 0.17, length(fracture_center)));
			crack = max(radial, crack * 0.81);
			color = mix(color, vec3(0.69, 0.88, 0.98), crack * 0.77);
		} else if (craft == 2) {
			crack = 0.0;
			color *= 1.0 - fracture * 0.20;
		} else {
			color = mix(color, color * 0.34, crack * 0.88);
		}
		height -= crack * 0.17;
	}
	if (finish_shift > 0.001 && craft == 1) {
		float rime = smoothstep(0.54, 0.92, place.y + finish_shift * 0.38 + grain * 0.21);
		color = mix(color, vec3(0.63, 0.81, 0.90), rime * finish_shift);
	}
	float molten = casting * smoothstep(0.14, 0.85, place.y + edge * 0.34 + coarse * 0.39);
	color = mix(color, vec3(0.31, 0.050, 0.007), molten * 0.74);
	// Distinct surface work for the five sets. Fade fine lines at a distance.
	vec2 q = planar ? place.xz : vec2(place.x + place.z * 0.79, place.y);
	q *= detail * 0.42;
	float ornament = 0.0;
	if (motif == 0) {
		float ridges = abs(sin(q.x * 2.2 + sin(q.y * 1.8) * 1.8 + coarse * 1.3));
		ornament = (1.0 - smoothstep(0.055, 0.24, ridges)) * fine;
		color = mix(color, color * 0.69 + accent.rgb * 0.31, ornament * 0.74);
	} else if (motif == 1) {
		vec2 cell = fract(q * 0.62) - 0.5;
		float orbit = abs(length(cell) - 0.30);
		ornament = (1.0 - smoothstep(0.012, 0.044, orbit)) * fine;
		color = mix(color, accent.rgb, ornament * 0.26);
	} else if (motif == 2) {
		float line_a = abs(sin(q.x * 1.85 + sin(q.y * 0.71)));
		float line_b = abs(sin(q.y * 2.55 + q.x * 0.31));
		ornament = (1.0 - smoothstep(0.025, 0.105, min(line_a, line_b))) * fine;
		color = mix(color, color * 0.74 + accent.rgb * 0.26, ornament * 0.72);
	} else if (motif == 3) {
		float step_line = abs(sin(q.x * 1.4) * cos(q.y * 1.4));
		ornament = (1.0 - smoothstep(0.025, 0.10, step_line)) * fine;
		color = mix(color, accent.rgb * 0.75 + color * 0.25, ornament * 0.34);
	} else {
		float flutes = abs(sin(q.x * 3.1 + q.y * 0.94 + coarse * 1.9));
		ornament = (1.0 - smoothstep(0.035, 0.17, flutes)) * fine;
		color = mix(color, accent.rgb, ornament * 0.32);
	}
	height += ornament * 0.13;
	ALBEDO = color;
	ROUGHNESS = clamp(roughness + (coarse - 0.5) * 0.17 + edge * 0.19, 0.25, 0.96);
	METALLIC = metalness;
	SPECULAR = 0.42;
	NORMAL = relief_normal(VERTEX, NORMAL, height * depth, 0.22);
	EMISSION = accent.rgb * (heat * (1.0 - finish_shift) * (0.10 + edge * 1.16)
		+ crack * (craft == 0 ? 1.05 : 0.20) + molten * 1.42);
}


