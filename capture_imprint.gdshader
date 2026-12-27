shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 primary : source_color;
uniform vec4 secondary : source_color;
uniform float time_in_shot : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.5;
uniform float radiance : hint_range(0.0, 1.5) = 0.75;
uniform int style = 0;
uniform int piece_form = 0;
uniform bool reduced = false;

float hash11(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float mark(float distance_to_line, float width) {
	return 1.0 - smoothstep(width * 0.48, width + min(0.033, fwidth(distance_to_line)), distance_to_line);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float age = time_in_shot;
	if (!reduced) {
		if (piece_form == 0) { p *= vec2(1.13, 1.02); }
		if (piece_form == 1) { p.x -= p.y * 0.27; }
		if (piece_form == 2) { p = vec2(p.x + 0.41 * p.y, p.y - 0.26 * p.x) * vec2(0.94, 1.05); }
	}
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float initial = 1.0 - smoothstep(0.04, 0.28, age);
	float tail = 1.0 - smoothstep(0.47, 1.0, age);
	float path = 0.13 + pow(age, 0.48) * 0.60;
	float radial = mark(abs(radius - path), 0.026 + strength * 0.010);
	float contact = exp(-dot(p * vec2(5.3, 10.1), p * vec2(5.3, 10.1))) * initial;
	float body = 0.0;
	float rims = 0.0;
	vec3 grain = primary.rgb;
	if (style == 0) {
		float wedge = (angle + 3.1416) * 1.27;
		float ring = radius * 7.0;
		float section = floor(wedge) * 17.0 + floor(ring);
		float offset = mix(hash11(section), hash11(section + 1.0), fract(ring)) * 0.44;
		float seam = abs(fract(wedge) - 0.27 - offset);
		float cracks = mark(seam, 0.039 + initial * 0.018) * smoothstep(0.10, 0.28, radius);
		float end = path * (0.50 + hash11(floor(wedge)) * 0.49);
		body = cracks * (1.0 - smoothstep(end, end + 0.12, radius)) * tail * 0.76;
		rims = radial * smoothstep(-0.08, 0.86, cos(angle * 9.0)) * initial * 0.24;
	} else if (style == 1) {
		float root = abs(sin(angle * 5.0 + radius * 12.0 + sin(angle * 3.0) * 0.44));
		float roots = mark(root, 0.23) * smoothstep(0.09, 0.30, radius);
		float sprawling = 1.0 - smoothstep(path, path + 0.12, radius);
		body = roots * sprawling * tail * 0.71;
		float seeds = smoothstep(0.65, 0.94, sin(angle * 15.0 - radius * 19.0));
		rims = seeds * radial * tail * 0.21;
		grain = mix(primary.rgb, secondary.rgb, 0.23 + radius * 0.55);
	} else if (style == 2) {
		float sector = floor((angle + 3.142) * 9.0);
		float filament = mark(abs(sin(angle * 9.0 + sin(radius * 12.0) * 0.22)), 0.20);
		float outgoing = smoothstep(-0.10, 0.62, p.y + radius * 0.22);
		float sparks = mark(abs(radius - path * (0.68 + hash11(sector) * 0.39)), 0.071) * filament;
		body = sparks * outgoing * tail * 0.88;
		rims = radial * initial * 0.42;
		grain = mix(primary.rgb, secondary.rgb, initial * 0.60);
	} else if (style == 3) {
		float lobes = cos(angle * 6.0);
		float branch = mark(abs(sin(angle * 6.0 + cos(radius * 24.0) * 0.39)), 0.18);
		float leading = path * (0.76 + lobes * 0.22);
		body = branch * smoothstep(0.12, 0.36, radius) * (1.0 - smoothstep(leading, leading + 0.16, radius)) * tail * 0.68;
		rims = mark(abs(radius - leading), 0.027) * tail * 0.54;
		grain = mix(primary.rgb, secondary.rgb, radius * 0.71);
	} else {
		float teeth = smoothstep(0.28, 0.85, cos(angle * 16.0 + floor(age * 5.0) * 0.44));
		float wheel = mark(abs(radius - path * 0.77), 0.027);
		float rim = mark(abs(radius - path), 0.036) * teeth;
		float spokes = mark(abs(sin(angle * 3.0)), 0.13);
		body = (rim + spokes * smoothstep(0.27, 0.51, radius) * (1.0 - smoothstep(path, path + 0.04, radius)) * 0.52) * tail;
		rims = wheel * tail * 0.55;
	}
	if (reduced) {
		body = 0.0;
		rims = mark(abs(radius - 0.32), 0.055) * (1.0 - smoothstep(0.0, 0.88, age)) * 0.55;
		contact *= 0.62;
	} else {
		float spread = smoothstep(0.04, 0.51, age);
		vec2 trail = vec2(p.x * (piece_form == 3 ? 5.2 : 8.6), p.y - spread * 0.23);
		float scuff = exp(-dot(trail, trail) * 2.1) * smoothstep(-0.19, 0.08, p.y);
		body += scuff * (1.0 - smoothstep(0.23, 0.78, age)) * (0.13 + strength * 0.18);
		if (piece_form == 3) {
			float outline = max(abs(p.x) * 1.09, abs(p.y));
			float corner = smoothstep(0.21, 0.72, abs(cos(angle * 2.0)));
			rims += mark(abs(outline - path * 0.72), 0.023) * corner * tail * 0.25;
		} else if (piece_form == 4) {
			float rhythm = smoothstep(0.51, 0.96, cos(angle * 11.0 + radius * 9.0));
			rims += mark(abs(radius - path * 0.77), 0.023) * rhythm * tail * 0.25;
		}
	}
	float outer_fade = 1.0 - smoothstep(0.70, 0.95, radius);
	ALBEDO = grain * (0.68 + radiance * 0.27);
	EMISSION = secondary.rgb * (contact + rims * 0.14) * radiance * 0.37;
	ALPHA = clamp(contact * 0.57 + (body + rims) * outer_fade, 0.0, 0.84) * (0.50 + strength * 0.45);
}

