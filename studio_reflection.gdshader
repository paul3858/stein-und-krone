shader_type sky;

uniform vec3 warm : source_color = vec3(1.0, 0.77, 0.53);
uniform vec3 cool : source_color = vec3(0.63, 0.83, 1.0);

void sky() {
	vec3 direction = normalize(EYEDIR);
	float hemisphere = smoothstep(-0.15, 0.82, direction.y);
	vec3 key_dir = normalize(vec3(-0.48, 0.74, 0.46));
	vec3 fill_dir = normalize(vec3(0.66, 0.42, -0.62));
	float key = pow(max(dot(direction, key_dir), 0.0), 19.0);
	float fill = pow(max(dot(direction, fill_dir), 0.0), 12.0);
	float horizon = pow(1.0 - abs(direction.y), 7.0);
	COLOR = mix(vec3(0.017, 0.022, 0.028), vec3(0.14, 0.17, 0.19), hemisphere);
	COLOR += warm * key * 1.48 + cool * fill * 0.77 + vec3(0.075, 0.076, 0.071) * horizon;
}
