shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 metal_color : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform float metalness : hint_range(0.0, 1.0) = 0.7;
uniform float surface_roughness : hint_range(0.0, 1.0) = 0.35;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.12;
varying vec3 object_pos;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float finish_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	object_pos = VERTEX;
}

void fragment() {
	// Irregular cast finish beneath fine, filtered machining marks.
	vec2 uv = vec2(object_pos.x + object_pos.z * 0.37,
		object_pos.y + object_pos.z * 0.76);
	float broad = finish_noise(uv * 2.7) * 0.65 + finish_noise(uv * 8.3) * 0.35;
	vec2 brush_uv = uv * vec2(5.0, 118.0);
	float filtered = 1.0 - smoothstep(0.40, 1.35, fwidth(brush_uv.y));
	float lines = (finish_noise(brush_uv) - 0.5) * filtered;
	float grain = (broad - 0.5) * 1.3 + lines * 0.7;
	ALBEDO = metal_color.rgb * (1.0 + grain * grain_amount);
	METALLIC = metalness;
	ROUGHNESS = clamp(surface_roughness + grain * grain_amount * 1.1, 0.08, 1.0);
}
