shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float radius = length((UV - vec2(0.5)) * 2.0);
	float soft_edge = 1.0 - smoothstep(0.52, 1.0, radius);
	ALBEDO = vec3(0.025, 0.032, 0.030);
	ALPHA = soft_edge * 0.48;
}
