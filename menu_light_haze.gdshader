shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.5, 0.8, 0.9, 1.0);
uniform float strength : hint_range(0.0, 0.2) = 0.105;

void fragment() {
	float horizontal = 1.0 - smoothstep(0.08, 0.49, abs(UV.x - 0.5));
	float vertical = smoothstep(0.0, 0.23, UV.y) * (1.0 - smoothstep(0.70, 1.0, UV.y));
	ALBEDO = tint.rgb;
	ALPHA = horizontal * horizontal * vertical * strength;
}
