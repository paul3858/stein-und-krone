shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 tint : source_color;
uniform float metallic = 0.0;
uniform float roughness = 0.55;
uniform float intensity = 0.7;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
varying vec3 model_point;

void vertex() {
	model_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cell = floor(model_point * 75.0);
	float grain = fract(sin(dot(cell, vec3(12.9898, 78.233, 64.07))) * 43758.5453);
	float edge = model_point.y * 1.39 + grain * 0.25 - phase * 1.24;
	if (edge < 0.0) {
		discard;
	}
	ALBEDO = tint.rgb * mix(0.88, 1.05, grain);
	METALLIC = metallic;
	ROUGHNESS = roughness;
	EMISSION = vec3(0.26, 0.67, 0.54) * intensity * (1.0 - smoothstep(0.0, 0.10, edge));
}
