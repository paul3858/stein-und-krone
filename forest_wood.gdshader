shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 wood_tint : source_color = vec4(0.55, 0.39, 0.24, 1.0);
uniform float density = 16.0;
uniform float roughness = 0.63;
uniform float depth = 0.012;
uniform bool planar = false;
uniform float bark_texture : hint_range(0.0, 1.0) = 0.0;
uniform float moss_cover : hint_range(0.0, 1.0) = 0.0;
uniform float moss_floor = 0.0;
uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
varying vec3 sample_point;
varying vec3 bark_world;

void vertex() {
	bark_world = planar || moss_cover > 0.0 ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : vec3(0.0);
	sample_point = planar ? bark_world : VERTEX;
}

void fragment() {
	if (scene_visibility < 0.999) {
		float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (dither >= scene_visibility) { discard; }
	}
	vec3 p = sample_point * density;
	float along = planar ? p.x : p.y;
	float across = planar ? p.z : p.x * 0.91 + p.z * 0.43;
	float drift = sin(along * 0.14 + sin(across * 0.29)) * 0.75
		+ sin(along * 0.47 - across * 0.22) * 0.29;
	float stream = across * 1.94 + drift + sin(p.z * 0.39 + along * 0.16) * 0.83;
	float pixel = fwidth(stream);
	float fibre = sin(stream * 2.35 + sin(along * 0.11)) * (1.0 - smoothstep(0.55, 1.45, pixel));
	float grain = smoothstep(0.58, 0.89, sin(stream)) * (1.0 - smoothstep(0.75, 2.6, pixel));
	float rubbing = sin(along * 1.58 + across * 4.12) * sin(across * 5.37) * (1.0 - smoothstep(0.48, 1.7, pixel));
	float knot = sin(across * 0.83 + drift * 1.9) * 0.057;
	float furrow = 0.0;
	if (bark_texture > 0.0) {
		float flow = p.x * 2.82 + p.z * 1.51 + sin(p.z * 0.83 - p.x * 0.67) * 1.64 +
			sin(p.y * 0.31 + p.z * 0.76) * 1.09 + sin(p.y * 0.66 - p.x * 1.28) * 0.41;
		float ridge = sin(flow) * 0.72 + sin(flow * 1.89 + p.y * 0.33) * 0.28;
		furrow = bark_texture * smoothstep(0.30, 0.72, ridge) * (1.0 - smoothstep(0.26, 1.9, fwidth(flow)));
	}
	vec3 du = dFdx(VERTEX);
	vec3 dv = dFdy(VERTEX);
	vec3 a = cross(dv, NORMAL);
	vec3 b = cross(NORMAL, du);
	float det = dot(du, a);
	float relief = (fibre * 0.15 - grain * 0.30 - furrow * 1.25) * depth;
	vec3 grad = (a * dFdx(relief) + b * dFdy(relief)) * sign(det) / max(abs(det), 0.00001);
	NORMAL = normalize(NORMAL - clamp(grad, vec3(-0.15), vec3(0.15)));
	ALBEDO = wood_tint.rgb * (0.97 - grain * 0.11 + fibre * 0.037 + rubbing * 0.030 + knot * 0.76 - furrow * 0.29);
	ROUGHNESS = clamp(roughness + grain * 0.10 - fibre * 0.04, 0.32, 0.94);
	SPECULAR = 0.33;
	if (moss_cover > 0.0) {
		vec2 surface = bark_world.xz + bark_world.y * vec2(0.39, 0.64);
		float patches = surface_noise(surface * 2.36);
		float edge = surface_noise(surface * 12.8);
		float grown = 1.0 - smoothstep(0.27, 1.18, bark_world.y - moss_floor + edge * 0.32);
		grown *= smoothstep(0.47, 0.79, patches * 0.69 + edge * 0.31) * moss_cover;
		vec3 moss = mix(vec3(0.059, 0.076, 0.028), vec3(0.112, 0.151, 0.053), edge);
		ALBEDO = mix(ALBEDO, moss, grown);
		ROUGHNESS = mix(ROUGHNESS, 0.93, grown);
	}
}
