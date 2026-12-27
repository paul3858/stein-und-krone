shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 glaze_color : source_color = vec4(0.9, 0.88, 0.8, 1.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_position;
	float flow = sin(p.x * 8.0 + p.z * 5.0 + sin(p.y * 6.0 - p.z * 3.0) * 1.7)
		+ sin(p.y * 11.0 + p.z * 6.0 + sin(p.x * 5.0) * 1.4);
	float hairline = 1.0 - smoothstep(0.015, 0.055 + fwidth(flow), abs(flow));
	float visible = 1.0 - smoothstep(0.07, 0.25, fwidth(flow));
	ALBEDO = glaze_color.rgb * (0.985 + flow * 0.012 - hairline * visible * 0.055);
	METALLIC = 0.12;
	ROUGHNESS = 0.23 + flow * 0.018;
	CLEARCOAT = 0.48;
	CLEARCOAT_ROUGHNESS = 0.19;
}
