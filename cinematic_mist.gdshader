shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform float drift = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float curl = sin(p.x * 9.0 + p.y * 7.0 + drift * 1.1 + sin(p.y * 12.0 - drift * 0.6));
	float striation = sin(p.x * 18.0 - p.y * 11.0 + drift * 0.8);
	float vapor = smoothstep(-0.15, 1.35, curl + striation * 0.38);
	float edges = 1.0 - smoothstep(0.1, 1.0, length(p));
	ALBEDO = vec3(0.34, 0.37, 0.36);
	ALPHA = vapor * edges * opacity;
}
