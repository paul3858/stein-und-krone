shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float progress = 0.0;
uniform float glow = 1.0;
uniform bool flow_mask = false;
uniform float flow_front = 1.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (flow_mask && UV.x > flow_front) {
		discard;
	}
	vec3 p = world_position;
	float flow = sin(p.x * 2.8 + p.z * 3.6 - progress * 24.0
		+ 1.8 * sin(p.z * 1.7 + p.y * 3.0 - progress * 13.0));
	float eddy = sin(p.x * 8.0 - p.z * 5.0 + p.y * 4.0 + progress * 17.0);
	float filament = smoothstep(0.45, 0.98, flow * 0.76 + eddy * 0.24);
	vec3 liquid = mix(vec3(0.35, 0.035, 0.006), vec3(0.95, 0.24, 0.022), filament);
	ALBEDO = liquid;
	METALLIC = 0.72;
	ROUGHNESS = mix(0.31, 0.16, filament);
	EMISSION = liquid * (0.18 + filament * 0.85) * glow;
}
