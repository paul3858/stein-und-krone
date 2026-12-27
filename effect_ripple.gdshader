shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform vec4 tint : source_color = vec4(1.0, 0.68, 0.32, 1.0);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float angle = atan(p.y, p.x + 0.0001);
	float distance_from_center = length(p);
	float wave_radius = mix(0.23, 0.78, phase * (2.0 - phase));
	float distortion = 0.034 * sin(angle * 9.0 - phase * 7.0) *
		sin(angle * 3.0 + phase * 4.0) * (1.0 - phase);
	float rim = abs(distance_from_center - wave_radius + distortion);
	float edge = 1.0 - smoothstep(0.012, 0.052, rim);
	float halo = 1.0 - smoothstep(0.03, 0.2, rim);
	float flecks = 0.68 + 0.32 * sin(angle * 24.0 - phase * 5.0);
	ALBEDO = tint.rgb;
	ALPHA = (edge * flecks * 0.55 + halo * 0.24) * (1.0 - phase) * strength;
}
