shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 surface_tint : source_color;
uniform vec4 warm_tint : source_color;
uniform vec4 cool_tint : source_color;
uniform float visibility = 1.0;
uniform float glow = 0.6;
uniform float relief = 1.0;
uniform int room_layout = 0;
uniform int ornament = 0;
varying vec2 tile_position;

void vertex() {
	tile_position = VERTEX.xz;
}

float engraving(float distance_to_edge, float width) {
	float aa = min(0.055, fwidth(distance_to_edge));
	return 1.0 - smoothstep(width * 0.48, width + aa, abs(distance_to_edge));
}

void fragment() {
	if (visibility < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= visibility) { discard; }
	}
	vec2 p = tile_position;
	float grain = surface_noise(p * 14.0);
	float broad = surface_noise(p * 1.6);
	float joint = 0.0;
	float motif = 0.0;
	float detail = 0.0;
	float facet = 0.0;
	if (room_layout == 0) {
		// Broad, offset inlays leave quiet stone between the gallery panels.
		vec2 pitch = vec2(5.2, 4.4);
		float row = floor(p.y / pitch.y + 0.5);
		vec2 q = (fract(p / pitch + vec2(mod(row, 2.0) * 0.5 + 0.5, 0.5)) - 0.5) * pitch;
		float r = length(q);
		float a = atan(q.y, q.x + 0.00001);
		float field = 1.0 - smoothstep(1.40, 1.62, r);
		if (ornament == 0) {
			vec2 fan = q + vec2(0.0, 0.68);
			float fr = length(fan);
			float fa = atan(fan.x, max(fan.y, 0.008));
			float fan_area = smoothstep(0.0, 0.12, fan.y) * (1.0 - smoothstep(1.42, 1.57, fr));
			motif = max(engraving(fr - 1.42, 0.027), engraving(fr - 1.25, 0.016)) * fan_area;
			detail = engraving(sin(fa * 8.0) * fr, 0.020) * fan_area * smoothstep(0.18, 0.48, fr);
		} else if (ornament == 1) {
			float orbit = length(vec2(q.x + q.y * 0.48, q.y * 1.55));
			motif = max(engraving(r - 1.13, 0.025), engraving(orbit - 1.13, 0.022));
			detail = max(engraving(r - 0.70, 0.016), engraving(sin(a * 8.0) * r, 0.025)
				* smoothstep(0.82, 0.86, r) * (1.0 - smoothstep(0.98, 1.05, r)));
		} else if (ornament == 2) {
			float frame = max(max(abs(q.x), abs(q.y)), (abs(q.x) + abs(q.y)) * 0.72);
			float flower = 0.61 + 0.18 * cos(a * 6.0);
			motif = max(engraving(frame - 1.19, 0.026), engraving(r - flower, 0.028));
			detail = max(engraving(frame - 1.06, 0.014), engraving(r - 0.21, 0.022));
		} else if (ornament == 3) {
			float diamond = abs(q.x) * 0.78 + abs(q.y);
			float left = abs(q.x + 0.43) * 0.85 + abs(q.y);
			float right = abs(q.x - 0.43) * 0.85 + abs(q.y);
			motif = max(engraving(diamond - 1.12, 0.026),
				max(engraving(left - 0.66, 0.022), engraving(right - 0.66, 0.022)));
			detail = engraving(diamond - 0.33, 0.018);
		} else {
			float sweep = q.y - 0.23 * sin(q.x * 2.0);
			float ends = 1.0 - smoothstep(1.15, 1.53, abs(q.x));
			motif = max(engraving(sweep - 0.35, 0.030), engraving(sweep + 0.35, 0.030)) * ends;
			detail = max(engraving(sweep, 0.017), engraving(sweep - 0.67, 0.017)) * ends;
		}
		motif *= field;
		detail *= field;
		// Sparse paving joints are independent of the decorative panels.
		vec2 slabs = fract(vec2(p.x / 3.25 + floor(p.y / 2.8) * 0.5, p.y / 2.8));
		joint = engraving(min(min(slabs.x, 1.0 - slabs.x) * 3.25,
			min(slabs.y, 1.0 - slabs.y) * 2.8), 0.016) * 0.56;
		facet = broad * 0.035;
	} else if (ornament == 0) {
		// Overlapping scallop shells and their curved growth ribs.
		float row = floor(p.y / 0.88);
		vec2 cell = fract(vec2(p.x / 1.08 + mod(row, 2.0) * 0.5, p.y / 0.88));
		vec2 q = vec2((cell.x - 0.5) * 1.08, (cell.y - 0.06) * 0.88);
		float r = length(q);
		float a = atan(q.x, max(q.y, 0.008));
		motif = max(engraving(r - 0.77, 0.025), engraving(r - 0.68, 0.013));
		detail = engraving(sin(a * 12.0) * r, 0.020) * smoothstep(0.08, 0.24, r) * (1.0-smoothstep(0.63, 0.75, r));
		joint = engraving(min(cell.x, 1.0-cell.x) * 1.08, 0.012) * 0.5;
		facet = smoothstep(0.10, 0.8, r) * 0.10;
	} else if (ornament == 1) {
		// Celestial charts, with oblique orbits inside each engraved disc.
		vec2 cell = fract(p / 1.72 + vec2(0.5)) - 0.5;
		vec2 q = cell * 1.72;
		float r = length(q);
		float a = atan(q.y, q.x + 0.00001);
		motif = max(engraving(r - 0.73, 0.024), engraving(r - 0.59, 0.015));
		float orbit = length(vec2(q.x + q.y * 0.62, q.y * 1.75));
		detail = max(engraving(orbit - 0.43, 0.019), engraving(r - 0.30, 0.012));
		detail = max(detail, engraving(sin(a * 12.0) * r, 0.025) * smoothstep(0.60, 0.65, r) * (1.0-smoothstep(0.73, 0.79, r)));
		joint = engraving(min(0.86-abs(q.x), 0.86-abs(q.y)), 0.014);
		facet = broad * 0.07;
	} else if (ornament == 2) {
		// Stamped porcelain tiles with four-petal flowers and square frames.
		float row = floor(p.y / 1.02);
		vec2 q = (fract(vec2(p.x / 1.02 + mod(row, 2.0) * 0.5, p.y / 1.02)) - 0.5) * 1.02;
		float square = max(abs(q.x), abs(q.y));
		float r = length(q);
		float a = atan(q.y, q.x + 0.00001);
		motif = max(engraving(square - 0.43, 0.022), engraving(square - 0.36, 0.012));
		detail = max(engraving(r - (0.19 + 0.075 * cos(a * 4.0)), 0.020), engraving(r - 0.065, 0.015));
		joint = engraving(square - 0.50, 0.020);
		facet = step(0.0, q.x * q.y) * 0.07;
	} else if (ornament == 3) {
		// Interlocking jade lozenges with a stepped key at their centres.
		vec2 q = (fract(p / 1.35 + vec2(0.5)) - 0.5) * 1.35;
		float diamond = abs(q.x) + abs(q.y);
		motif = max(engraving(diamond - 0.59, 0.024), engraving(diamond - 0.49, 0.013));
		float key = max(abs(q.x + q.y * 0.35), abs(q.y - q.x * 0.35));
		detail = max(engraving(key - 0.23, 0.019), engraving(key - 0.12, 0.012));
		joint = engraving(diamond - 0.67, 0.014);
		facet = (q.x * q.y > 0.0 ? 0.11 : 0.0);
	} else {
		// Long crystal seams and offset ribbons in the polar ice.
		float wave = p.y * 2.25 + 0.48 * sin(p.x * 1.8) + 0.16 * sin(p.x * 4.6);
		float band = fract(wave);
		motif = max(engraving(band - 0.24, 0.048), engraving(band - 0.72, 0.027));
		float seam = fract(p.x * 1.2 + floor(wave) * 0.43 + p.y * 0.37);
		detail = engraving(seam - 0.5, 0.028) * smoothstep(0.27, 0.42, band) * (1.0-smoothstep(0.60, 0.70, band));
		joint = engraving(fract(p.x * 0.63 - p.y * 0.42) - 0.5, 0.015);
		facet = surface_hash(floor(vec2(p.x * 0.63 - p.y * 0.42, wave))) * 0.13;
	}
	// The large central panels carry a second, more legible theme motif.
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float panel = smoothstep(0.65, 1.0, radius) * (1.0 - smoothstep(2.10, 2.25, radius))
		* float(room_layout != 0);
	float centre_ink = 0.0;
	if (ornament == 0) {
		float scallop = 1.55 + 0.22 * cos(angle * 10.0);
		centre_ink = max(engraving(radius - scallop, 0.032), engraving(radius - scallop - 0.12, 0.018));
		centre_ink = max(centre_ink, engraving(sin(angle * 20.0) * radius, 0.025)
			* smoothstep(1.55, 1.72, radius) * (1.0-smoothstep(1.98, 2.10, radius)));
	} else if (ornament == 1) {
		float orbit = length(vec2(p.x + p.y * 0.43, p.y * 1.42));
		centre_ink = max(engraving(radius - 1.58, 0.027), engraving(orbit - 1.57, 0.024));
		centre_ink = max(centre_ink, engraving(sin(angle * 24.0) * radius, 0.026)
			* smoothstep(1.78, 1.83, radius) * (1.0-smoothstep(2.03, 2.10, radius)));
	} else if (ornament == 2) {
		float petals = 1.48 + 0.27 * cos(angle * 8.0);
		centre_ink = max(engraving(radius - petals, 0.035), engraving(radius - petals + 0.12, 0.016));
		centre_ink = max(centre_ink, engraving(radius - 1.92, 0.020));
	} else if (ornament == 3) {
		float lozenge = max(abs(p.x) * 0.77 + abs(p.y) * 0.43, abs(p.y));
		centre_ink = max(engraving(lozenge - 1.56, 0.034), engraving(lozenge - 1.76, 0.021));
		centre_ink = max(centre_ink, engraving(sin(angle * 8.0) * radius, 0.018));
	} else {
		float ribbon = p.y * 1.6 + sin(p.x * 2.1) * 0.28;
		centre_ink = max(engraving(fract(ribbon) - 0.20, 0.043), engraving(fract(ribbon) - 0.72, 0.021));
	}
	motif = max(motif * (1.0 - panel * 0.65), centre_ink * panel);
	detail *= 1.0 - panel * 0.70;

	// Each event occupies a different architectural floor plan.
	float outline = radius;
	if (room_layout == 1) {
		outline = max(abs(p.x) * 0.78, abs(p.y));
	} else if (room_layout == 2) {
		outline = max(abs(p.x) * 0.86 + abs(p.y) * 0.50, abs(p.y));
	} else if (room_layout == 4) {
		outline = max(abs(p.x) * 0.69 + abs(p.y) * 0.40, abs(p.y));
	}
	float border = room_layout == 0 ? 0.0 :
		max(engraving(outline - 2.22, 0.031), engraving(outline - 2.35, 0.018));
	float ink = max(motif, border);
	if (room_layout == 0) {
		ink *= 0.42;
		detail *= 0.48;
	}
	vec3 color = surface_tint.rgb * (0.68 + broad * 0.16 + grain * 0.06 + facet);
	color *= 1.0 - joint * 0.30;
	if (room_layout == 0) {
		// Soft contact shading under the central dais and the four floor groups.
		float dais_distance = max(abs(p.x), abs(p.y)) - 5.67;
		vec2 along_x = vec2(max(abs(p.x) - 1.55, 0.0), abs(p.y) - 10.65);
		vec2 along_y = vec2(max(abs(p.y) - 1.55, 0.0), abs(p.x) - 10.65);
		float sculpture_distance = min(length(along_x), length(along_y));
		float contact = (1.0 - smoothstep(0.0, 0.72, dais_distance)) * 0.27;
		contact += (1.0 - smoothstep(0.42, 0.95, sculpture_distance)) * 0.22;
		color *= 1.0 - contact;
	}
	color = mix(color, cool_tint.rgb * 0.52, detail * 0.43);
	color = mix(color, warm_tint.rgb * 0.64, ink * 0.69);
	ALBEDO = color;
	METALLIC = 0.13 + ink * 0.43 + detail * 0.10;
	ROUGHNESS = clamp(0.76 - ink * 0.31 + grain * 0.06, 0.28, 0.9);
	EMISSION = warm_tint.rgb * ink * glow * 0.025;
	float height = (broad - 0.5) * 0.006 + ink * 0.006 + detail * 0.003 - joint * 0.006;
	NORMAL = relief_normal(VERTEX, NORMAL, height * relief, 0.26);
}
