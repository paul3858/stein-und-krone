shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.6;
uniform bool roots = false;

float grit(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	p.y -= phase * 0.085;
	float angle = atan(p.y, p.x + 0.0001);
	float reach = 0.46 + 0.25 * phase;
	float grain = grit(floor(p * 36.0));
	float uneven = sin(angle * 7.0 + 1.72) * 0.031 + sin(angle * 17.0) * 0.012;
	float radius = length(p * vec2(1.02, 0.92));
	float edge = abs(radius - reach - uneven);
	float rim = 1.0 - smoothstep(0.022, 0.095, edge);
	float dirt = (1.0 - smoothstep(reach * 0.82, reach + 0.15, radius)) * (0.25 + 0.45 * grain);
	float motes = step(0.76, grain) * (1.0 - smoothstep(0.034, 0.145, edge));
	float veins = pow(0.5 + 0.5 * sin(angle * 6.0 + radius * 9.0), 11.0) * rim;
	float detail = roots ? veins * 0.71 + motes * 0.27 : rim * (0.08 + grain * 0.23) + motes * 0.65;
	ALBEDO = mix(vec3(0.045, 0.031, 0.023), tint.rgb, clamp(detail + grain * 0.06, 0.0, 1.0));
	ALPHA = (dirt * 0.60 + detail) * strength * pow(1.0 - phase, 1.7);
}
