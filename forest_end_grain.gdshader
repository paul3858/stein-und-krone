shader_type spatial;
render_mode diffuse_burley;

uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
varying vec2 sample_point;

void vertex() {
	sample_point = VERTEX.xz - vec2(0.055, -0.088);
}

void fragment() {
	if (scene_visibility < 0.999) {
		float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (dither >= scene_visibility) { discard; }
	}
	vec2 p = sample_point * vec2(1.0, 1.09);
	float r = length(p);
	float yaw = atan(p.y, p.x);
	float ring_pos = r * 55.0 + sin(r * 26.0) * 1.02 + sin(yaw * 4.0 + r * 11.0) * min(r * 1.3, 0.67);
	float band = smoothstep(0.30, 0.90, cos(ring_pos)) * (1.0 - smoothstep(0.42, 2.45, fwidth(ring_pos)));
	float direction = yaw + sin(r * 25.0 + yaw * 2.0) * 0.015;
	float gap = 1.0 - smoothstep(0.003, 0.024, abs(sin(direction * 4.0 + 0.75)));
	float split = gap * smoothstep(0.34 + 0.28 * sin(yaw * 3.0 + 1.0), 0.85, r);
	vec3 wood = mix(vec3(0.22, 0.106, 0.041), vec3(0.50, 0.304, 0.135), smoothstep(0.13, 0.89, r));
	ALBEDO = wood * (1.0 - band * 0.27 - split * 0.8 + sin(p.x * 101.0 + p.y * 18.0) * 0.025);
	ROUGHNESS = 0.83 + split * 0.14 - band * 0.045;
}
