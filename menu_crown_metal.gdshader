shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 alloy : source_color;
uniform bool engraved = true;
uniform float metalness = 0.78;
uniform float roughness = 0.43;
varying vec3 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = surface_position;
	float angle = atan(p.z, p.x);
	vec2 grain_uv = vec2(p.x + p.z * 0.82, p.y + p.z * 0.24);
	float coarse = surface_noise(grain_uv * 6.4);
	float hammer = surface_noise(grain_uv * 12.5 + coarse * 0.49);
	float hair = surface_noise(vec2(angle * 119.0, p.y * 96.0));
	float wear = (1.0 - smoothstep(0.007, 0.039, length(fwidth(grain_uv)))) * hair;
	float ornament = 0.0;
	if (engraved) {
		float stem = abs(abs(fract(p.y * 1.5 + 0.12) - 0.5) - 0.17 - cos(angle * 20.0) * 0.093);
		float scroll = 1.0 - smoothstep(0.014, 0.047 + fwidth(stem), stem);
		float row = 1.0 - smoothstep(0.17, 0.23, abs(p.y - 0.41));
		ornament = scroll * row;
	}
	float oxidation = smoothstep(0.54, 0.84, coarse * 0.76 + ornament * 0.37);
	ALBEDO = alloy.rgb * (0.84 + coarse * 0.18 + hammer * 0.06 + wear * 0.047 - ornament * 0.19);
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.74, 0.78, 0.63), oxidation * 0.51);
	ROUGHNESS = clamp(roughness + (coarse - 0.5) * 0.14 - wear * 0.061 + ornament * 0.12 + oxidation * 0.17, 0.22, 0.86);
	METALLIC = metalness;
	float height = hammer * 0.004 + coarse * 0.004 + wear * 0.0007 - ornament * 0.007;
	NORMAL = relief_normal(VERTEX, NORMAL, height, 0.24);
}

