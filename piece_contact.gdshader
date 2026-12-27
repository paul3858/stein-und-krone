shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform float contact : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec2 offset = (UV - vec2(0.5)) * 2.0;
	float weight = 1.0 - smoothstep(0.03, 1.0, dot(offset, offset));
	float footprint = 1.0 - smoothstep(0.39, 0.76, length(offset + vec2(0.0, 0.075)));
	ALBEDO = vec3(0.016, 0.017, 0.014);
	ALPHA = density * mix(weight * weight, max(footprint * 0.88, weight * weight * 0.55), contact);
}
