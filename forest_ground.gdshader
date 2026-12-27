shader_type spatial;
render_mode diffuse_burley;

#include "res://arena_surface.gdshaderinc"

uniform int room = 0;
uniform float visibility = 1.0;
uniform float glow = 0.8;
uniform float water_age = 0.0;
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform float vault_floor_fill : hint_range(0.0, 1.0) = 0.0;
varying vec2 place;

void vertex() { place = VERTEX.xz; }

void fragment() {
	if (visibility < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= visibility) { discard; }
	}
	vec2 p = place;
	float ripple = 0.0;
	float spread = surface_noise(p * 0.81 + surface_noise(p * 0.27) * 2.02);
	float clumps = surface_noise(p * 5.3) - 0.5;
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	float grit = (surface_noise(p * 28.0) - 0.5) * (1.0 - smoothstep(0.020, 0.061, footprint));
	float mineral = surface_noise(p * vec2(15.0, 37.0) + clumps);
	float needles = smoothstep(0.71, 0.92, mineral) * (1.0 - smoothstep(0.018, 0.055, footprint));
	float moss = smoothstep(0.28, 0.72, spread + clumps * 0.33 + grit * 0.075);
	vec3 soil = mix(vec3(0.045, 0.031, 0.020), vec3(0.088, 0.059, 0.031), spread + 0.18);
	vec3 undergrowth = mix(vec3(0.057, 0.090, 0.031), vec3(0.111, 0.149, 0.055), spread);
	if (room == 3) { soil *= 0.67; undergrowth *= 0.55; }
	if (room == 1) { soil *= 1.26; undergrowth *= 0.80; }
	float water = 0.0;
	float wet_bank = 0.0;
	float shallows = 0.0;
	if (room == 2) {
		vec2 bank = p * vec2(0.91, 1.14);
		ripple = sin(length(bank) * 21.0 + surface_noise(p * 3.1) * 1.12 - water_age * 2.2) * 0.69;
		ripple += sin(dot(p, vec2(15.0, 11.0)) + spread * 4.0 + water_age * 1.3) * 0.31;
		float angle = atan(bank.y, bank.x);
		float shore = 1.54 + 0.18 * sin(angle * 3.0 + 0.5) + 0.09 * cos(angle * 5.0 + 0.7) + 0.044 * sin(angle * 9.0);
		float edge = length(bank) - shore + (surface_noise(p * 16.0) - 0.5) * 0.035;
		water = 1.0 - smoothstep(-0.085, 0.026, edge);
		wet_bank = 1.0 - smoothstep(0.056, 0.31, abs(edge) + spread * 0.085);
		shallows = smoothstep(-0.88, -0.11, edge) * water;
	}
	vec3 pond = mix(vec3(0.035, 0.102, 0.081), vec3(0.137, 0.216, 0.112), shallows * 0.73 + ripple * 0.033);
	vec3 floor_tint = mix(soil, undergrowth, moss) * (1.0 + grit * 0.20 + clumps * 0.31);
	floor_tint += vec3(0.044, 0.028, 0.014) * needles * (1.0 - moss * 0.72);
	floor_tint *= mix(vec3(1.0), vec3(0.60, 0.58, 0.37), wet_bank);
	if (room == 0) {
		float radius = length(p);
		float shade = smoothstep(5.5, 10.2, radius + spread * 1.85);
		floor_tint *= mix(vec3(0.94, 1.02, 0.80), vec3(0.38, 0.54, 0.43), shade);
		float opening = smoothstep(0.41, 0.79, surface_noise(p * 0.72 + clumps * 0.21));
		float sunlit = opening * (1.0 - shade * 0.61) * smoothstep(5.1, 6.4, radius);
		floor_tint *= mix(vec3(0.78, 0.86, 0.78), vec3(1.22, 1.13, 0.87), sunlit);
		AO = mix(0.66, 1.0, smoothstep(5.4, 6.09, radius)) * (1.0 - shade * 0.24);
		AO_LIGHT_AFFECT = 0.27;
	}
	ALBEDO = mix(floor_tint, pond, water);
	float ground_height = clumps * 0.021 + grit * 0.006 + needles * 0.001;
	NORMAL = relief_normal(VERTEX, NORMAL, relief * mix(ground_height, ripple * 0.0017, water), 0.26);
	float light = exp(-dot(p * vec2(0.12, 0.18), p * vec2(0.12, 0.18))) * (0.50 + spread * 0.12);
	EMISSION = glow * (ALBEDO * light * 0.23 + water * pond * 0.06);
	if (vault_floor_fill > 0.0) {
		// Keep the low-lit Compatibility floor above the display's black point.
		// Drive the fill with the same soil and moss detail as the lit surface.
		EMISSION += vault_floor_fill * (vec3(0.086, 0.083, 0.054) + floor_tint * 1.55)
			* (0.76 + spread * 0.34 + clumps * 0.16);
	}
	ROUGHNESS = mix(0.76 + moss * 0.14 - wet_bank * 0.16 + grit * 0.08, 0.24 + ripple * 0.044, water);
	SPECULAR = mix(0.28, 0.46, water);
}
