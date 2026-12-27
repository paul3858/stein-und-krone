shader_type canvas_item;
render_mode unshaded;

uniform sampler2D previous_frame : filter_linear, repeat_disable;
uniform float aspect = 1.6;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform int style = 0;
uniform vec4 accent : source_color = vec4(0.8, 0.65, 0.35, 1.0);
uniform vec4 secondary : source_color = vec4(0.3, 0.8, 0.8, 1.0);

float line_at(float value, float width) {
	return 1.0 - smoothstep(width, width + 0.0018, abs(value));
}

// Motifs occupy a narrow band outside the opening. Angular coordinates wrap at 1.
float ornament(float s, float edge, float radius, float phase) {
	if (style == 1) {
		// Slanted leaf outlines and their central veins.
		float x = fract(s * 14.0 - phase * 0.35) - 0.5;
		float y = edge - 0.024 - x * 0.014;
		float d = length(vec2(x * 2.15, y / 0.010));
		return max((1.0 - smoothstep(0.09, 0.25, abs(d - 1.0))) * 0.85,
			line_at(y, 0.0007) * (1.0 - smoothstep(0.28, 0.46, abs(x))) * 0.7);
	}
	if (style == 2) {
		// Short, slanted embers travel along the forge rim.
		float cell = s * 31.0 + phase * 0.7;
		float x = fract(cell) - 0.5;
		float seed = fract(sin(mod(floor(cell), 31.0) * 7.13 + 1.7) * 18.31);
		float y = edge - 0.012 - seed * 0.031 - x * 0.018;
		return line_at(y, 0.0015) * (1.0 - smoothstep(0.09, 0.19, abs(x)));
	}
	if (style == 3) {
		// Angular ice facets form a broken, crystalline ridge.
		float facet = abs(fract(s * 20.0 + phase * 0.18) * 2.0 - 1.0);
		return max(line_at(edge - 0.012 - facet * 0.022, 0.0015),
			line_at(edge - 0.039 + facet * 0.005, 0.0008) * 0.55);
	}
	if (style == 4) {
		// Square gear teeth and two fine concentric tracks.
		float tooth = abs(fract(s * 40.0 - phase * 0.65) - 0.5);
		float block = (1.0 - smoothstep(0.22, 0.27, tooth))
			* (1.0 - smoothstep(0.005, 0.007, abs(edge - 0.023)));
		return max(block * 0.85, line_at(edge - 0.034, 0.0008) * 0.6);
	}
	if (style == 5) {
		// Uneven bubbles drift around the coral opening.
		float cell = s * 27.0 + phase * 0.42;
		float seed = fract(sin(mod(floor(cell), 27.0) * 8.31 + 2.0) * 17.73);
		float arc = (fract(cell) - 0.5) * 6.283185 * max(radius, 0.08) / 27.0;
		float size = mix(0.0035, 0.0075, seed);
		float y = edge - mix(0.015, 0.038, seed);
		return line_at(length(vec2(arc, y)) - size, 0.0010);
	}
	if (style == 6) {
		// Crossing astronomical orbits and small star points.
		float a = sin(s * 18.849556 + phase * 1.4);
		float b = sin(s * 31.415927 - phase * 0.8);
		float orbit = max(line_at(edge - 0.022 - a * 0.009, 0.0011),
			line_at(edge - 0.030 + b * 0.008, 0.0009));
		float x = abs(fract(s * 12.0 + phase * 0.18) - 0.5);
		float star = (1.0 - smoothstep(0.035, 0.075, x)) * line_at(edge - 0.035, 0.0025);
		return max(orbit * 0.75, star);
	}
	if (style == 7) {
		// Scalloped porcelain petals and fine painted borders.
		float petal = 0.5 + 0.5 * cos(s * 113.097336 + phase * 0.4);
		return max(line_at(edge - 0.015 - petal * 0.012, 0.0013),
			line_at(edge - 0.034, 0.0009) * 0.65);
	}
	if (style == 8) {
		// Interwoven jade ribbons alternate over and under one another.
		float wave = sin(s * 62.831853 + phase * 1.7);
		float a = line_at(edge - 0.023 - wave * 0.009, 0.0014);
		float b = line_at(edge - 0.023 + wave * 0.009, 0.0014);
		return max(a, b * 0.78);
	}
	if (style == 9) {
		// Broad aurora folds with a sharper crystalline inner edge.
		float wave = sin(s * 31.415927 + phase * 2.0);
		float fold = abs(fract(s * 16.0 - phase * 0.3) * 2.0 - 1.0);
		return max(line_at(edge - 0.024 - wave * 0.011, 0.0022) * 0.8,
			line_at(edge - 0.012 - fold * 0.012, 0.0010));
	}
	// Stone blocks have staggered mortar joints and a double engraved edge.
	float joint = abs(fract(s * 24.0 + phase * 0.10) - 0.5);
	float seam = (1.0 - smoothstep(0.025, 0.07, joint))
		* (1.0 - smoothstep(0.007, 0.009, abs(edge - 0.022)));
	return max(seam, max(line_at(edge - 0.013, 0.0009), line_at(edge - 0.031, 0.0009)) * 0.7);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float distance_to_center = length(p);
	float radius = mix(-0.035, 0.5 * length(vec2(aspect, 1.0)) + 0.08, progress);
	float edge = distance_to_center - radius;
	if (edge < -0.065) {
		COLOR = vec4(0.0);
	} else if (edge > 0.065) {
		COLOR = texture(previous_frame, UV);
	} else {
		float s = fract(atan(p.y, p.x + 0.00001) / 6.283185 + 0.5);
		float life = sin(s * 18.849556 - progress * 10.0);
		float outside = smoothstep(-0.003, 0.003, edge);
		float glow = exp(-abs(edge) * 32.0) * 0.38
			* (1.0 - smoothstep(0.048, 0.065, abs(edge)));
		float rim = line_at(edge, 0.0015);
		float inner = line_at(edge + 0.017, 0.001);
		float motif = ornament(s, edge, radius, progress * 6.283185);
		// A moving reflection travels along the solid rim as it opens.
		float glint = pow(max(0.0, cos((s * 2.0 - progress * 0.72) * 6.283185)), 24.0) * rim;
		float light = clamp((glow + rim * 0.80 + inner * 0.30 + motif * 0.70 + glint * 0.34) * intensity, 0.0, 1.0);
		vec3 tint = mix(secondary.rgb, accent.rgb, 0.62 + 0.22 * life);
		vec3 old_color = texture(previous_frame, UV).rgb;
		COLOR = vec4(mix(old_color, tint * (1.0 + rim * intensity * 0.3), light), max(outside, light));
	}
}
