shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform float phase = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint : source_color = vec4(0.48, 0.72, 0.67, 1.0);
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz;
	// Crossing waves distort one another into uneven, soft caustic pools.
	vec2 warp = vec2(
		sin(dot(p, vec2(0.71, 1.13)) + phase * 0.32),
		sin(dot(p, vec2(-0.93, 0.56)) - phase * 0.27)
	) * 0.27;
	vec2 q = p + warp;
	float field = sin(dot(q, vec2(1.83, 0.73)) + phase * 0.40)
		+ 0.78 * sin(dot(q, vec2(-1.16, 2.12)) - phase * 0.31)
		+ 0.46 * sin(dot(q, vec2(0.72, -1.47)) + phase * 0.23);
	float distance_to_ridge = abs(field);
	float aa = min(fwidth(field) * 0.50, 0.16);
	float ridge = 1.0 - smoothstep(0.025, 0.17 + aa, distance_to_ridge);
	float soft = 1.0 - smoothstep(0.10, 0.68, distance_to_ridge);
	float pool = 0.5 + 0.5 * sin(dot(p, vec2(0.48, 0.27)) + phase * 0.18);
	pool *= 0.65 + 0.35 * sin(dot(p, vec2(-0.31, 0.61)) - phase * 0.13);
	pool = smoothstep(0.04, 0.68, pool);
	float edge = max(abs(p.x), abs(p.y));
	// Keep the board clear and fade the projection before the hall walls.
	float mask = smoothstep(5.5, 6.8, edge) * (1.0 - smoothstep(13.0, 14.5, edge));
	ALBEDO = tint.rgb;
	ALPHA = (ridge * 0.76 + soft * 0.24) * mask * (0.22 + 0.78 * pool) * strength * 0.17;
}
