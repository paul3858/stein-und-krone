shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform int style = 1;
uniform float phase = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint : source_color = vec4(0.65, 0.53, 1.0, 1.0);
uniform vec4 secondary : source_color = vec4(1.0, 0.88, 0.67, 1.0);
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz;
	float edge = max(abs(p.x), abs(p.y));
	float board_clear = smoothstep(5.5, 6.8, edge) * (1.0 - smoothstep(13.0, 14.5, edge));
	// Each gallery has a principal exhibit on its own side of the hall.
	bool horizontal = abs(p.x) > abs(p.y);
	vec2 local = horizontal ? vec2(p.y, abs(p.x) - 10.65) : vec2(p.x, abs(p.y) - 10.65);
	float seam = smoothstep(0.0, 0.85, abs(abs(p.x) - abs(p.y)));
	float radius = length(local);
	float angle = atan(local.y, local.x + 0.00001);
	float light = 0.0;
	float blend = 0.0;
	if (style == 1) {
		// Slow, interrupted meridians around the observatory instruments.
		float ring = abs(radius - (1.65 + 0.10 * sin(angle * 3.0 + phase * 0.30)));
		float arc = 0.5 + 0.5 * cos(angle * 3.0 - phase * 0.36);
		light = (1.0 - smoothstep(0.035, 0.24, ring)) * pow(arc, 2.0);
		light += (1.0 - smoothstep(0.10, 0.53, abs(radius - 2.38)))
			* (0.28 + 0.24 * cos(angle * 6.0 + phase * 0.24));
		blend = arc * 0.27;
	} else if (style == 2) {
		// Broad, warm pools and a faint moving petal shadow from the porcelain lamps.
		float shifted = length(local + vec2(0.18 * sin(phase * 0.42), 0.0));
		float pool = 1.0 - smoothstep(0.35, 3.30, shifted);
		float petals = 0.70 + 0.30 * cos(angle * 6.0 + sin(phase * 0.30) * 0.52);
		light = pool * mix(1.0, petals, smoothstep(0.24, 1.2, radius));
		blend = 0.80;
	} else if (style == 3) {
		// Layered seal contours, moving gently across the jade inlay.
		float diamond = abs(local.x) * 0.78 + abs(local.y);
		float drift = 0.10 * sin(phase * 0.37 + local.x * 0.34);
		float contour = min(abs(diamond - 1.28 - drift), abs(diamond - 2.04 - drift));
		light = (1.0 - smoothstep(0.03, 0.29, contour)) * 0.74;
		light += (1.0 - smoothstep(0.22, 1.12, diamond)) * 0.23;
		blend = 0.18;
	} else if (style == 4) {
		// Wide, overlapping aurora bands sweep across the ice floor.
		float sweep = p.x * 0.49 + p.y * 0.88 + 1.20 * sin(p.x * 0.32 - phase * 0.22);
		float band = 0.5 + 0.5 * sin(sweep - phase * 0.42);
		float veil = 0.5 + 0.5 * sin(p.x * 0.27 - p.y * 0.43 + phase * 0.19);
		light = smoothstep(0.36, 0.92, band) * (0.40 + 0.60 * veil);
		blend = veil * 0.38;
	}
	ALBEDO = mix(tint.rgb, secondary.rgb, blend);
	ALPHA = light * board_clear * (style == 4 ? 1.0 : seam) * strength * 0.16;
}
