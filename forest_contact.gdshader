shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
uniform float density : hint_range(0.0, 1.0) = 0.56;

void fragment() {
	float falloff = 1.0 - smoothstep(0.06, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = vec3(0.018, 0.023, 0.011);
	ALPHA = falloff * falloff * density * scene_visibility;
}
