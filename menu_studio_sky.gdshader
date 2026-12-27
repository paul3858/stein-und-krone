shader_type sky;

uniform vec3 warm : source_color = vec3(1.0, 0.75, 0.47);
uniform vec3 cool : source_color = vec3(0.52, 0.78, 0.86);

// Soft studio panels in the reflection environment. The hall is the backdrop.
float panel(vec3 direction, vec3 axis, vec3 right, vec2 extent) {
	vec3 up = normalize(cross(axis, right));
	float facing = dot(direction, axis);
	vec2 p = vec2(dot(direction, right), dot(direction, up)) / max(facing, 0.001);
	vec2 edge = 1.0 - smoothstep(extent * 0.70, extent, abs(p));
	return edge.x * edge.y * step(0.0, facing);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 key_axis = normalize(vec3(-0.49, 0.69, 0.53));
	vec3 key_right = normalize(cross(vec3(0.0, 1.0, 0.0), key_axis));
	vec3 rim_axis = normalize(vec3(0.68, 0.43, -0.59));
	vec3 rim_right = normalize(cross(vec3(0.0, 1.0, 0.0), rim_axis));
	float sky_light = smoothstep(-0.2, 0.9, d.y);
	COLOR = mix(vec3(0.025, 0.035, 0.040), vec3(0.14, 0.18, 0.19), sky_light);
	COLOR += warm * panel(d, key_axis, key_right, vec2(0.42, 0.80)) * 3.2;
	COLOR += cool * panel(d, rim_axis, rim_right, vec2(0.24, 0.73)) * 2.4;
	COLOR += cool * pow(max(dot(d, rim_axis), 0.0), 8.0) * 0.25;
}
