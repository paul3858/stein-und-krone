shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 stone_color : source_color = vec4(0.4, 0.44, 0.41, 1.0);
uniform float texture_scale = 15.0;
uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
uniform float stone_roughness : hint_range(0.1, 1.0) = 0.54;
uniform float relief : hint_range(0.0, 0.04) = 0.013;
uniform bool world_pattern = false;
uniform vec4 fracture = vec4(0.0);
uniform vec3 fracture_direction = vec3(0.0, 0.0, 1.0);
varying vec3 stone_position;
varying vec3 fragment_world;

void vertex() {
	fragment_world = world_pattern || fracture.w > 0.0 ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : vec3(0.0);
	stone_position = world_pattern ? fragment_world : VERTEX;
}

void fragment() {
	if (scene_visibility < 0.998) {
		vec2 noise_cell = floor(FRAGCOORD.xy);
		float threshold = fract(52.9829189 * fract(dot(noise_cell, vec2(0.06711056, 0.00583715))));
		if (threshold >= scene_visibility) {
			discard;
		}
	}
	vec3 p = stone_position * texture_scale;
	float drift = sin(p.x * 0.19 + p.z * 0.27 + sin(p.y * 0.23) * 1.5) * 1.85
		+ sin(p.y * 0.41 - p.z * 0.33 + sin(p.x * 0.64 - p.z * 0.19)) * 0.7;
	float strata = sin(p.x * 0.51 + p.y * 0.87 + p.z * 0.32 + drift);
	float veins = smoothstep(0.78, 0.985, abs(strata)) *
		smoothstep(-0.75, 0.68, sin(p.x * 0.31 - p.z * 0.19 + sin(p.y * 0.51)));
	float grain = sin(p.x * 2.7 + sin(p.z * 2.1)) * sin(p.y * 1.7 + p.z * 2.7);
	float pores = sin(dot(p, vec3(7.7, 4.1, 5.3))) * sin(dot(p, vec3(-6.9, 3.2, 8.3)));
	vec3 footprint = fwidth(p);
	float sampling = max(footprint.x, max(footprint.y, footprint.z));
	grain *= 1.0 - smoothstep(0.21, 0.69, sampling);
	pores *= 1.0 - smoothstep(0.09, 0.43, sampling);

	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 across = cross(dy, NORMAL);
	vec3 along = cross(NORMAL, dx);
	float determinant = dot(dx, across);
	float height = (strata * 0.24 + grain * 0.17 + pores * 0.065) * relief;
	vec3 gradient = (across * dFdx(height) + along * dFdy(height)) * sign(determinant);
	NORMAL = normalize(NORMAL - clamp(gradient / max(abs(determinant), 0.00001), vec3(-0.19), vec3(0.19)));
	ALBEDO = stone_color.rgb * (0.99 + strata * 0.026 + grain * 0.044 + veins * 0.082 + pores * 0.021)
		* mix(0.29, 1.0, scene_visibility);
	ROUGHNESS = clamp(stone_roughness + grain * 0.055 + pores * 0.035 - veins * 0.07, 0.19, 0.91);
	SPECULAR = 0.48;
	if (fracture.w > 0.0) {
		vec3 delta = fragment_world - fracture.xyz;
		float crosswise = dot(delta.xz, vec2(fracture_direction.z, -fracture_direction.x));
		float along_hit = dot(delta.xz, fracture_direction.xz);
		float flaw = sin(crosswise * 34.0 + along_hit * 6.0) * 0.024 + sin(crosswise * 78.0) * 0.011;
		float cut = abs(delta.y + crosswise * 0.31 + flaw);
		float branch = abs(delta.y - crosswise * 0.86 + flaw * 0.69 - 0.035);
		cut = min(cut, branch + max(0.0, -crosswise));
		float width = 0.007 + 0.027 * fracture.w;
		float opening = (1.0 - smoothstep(width * 0.39, width + fwidth(cut), cut));
		opening *= (1.0 - smoothstep(0.07, 0.39 + 0.20 * fracture.w, length(delta))) * fracture.w;
		ALBEDO *= 1.0 - opening * 0.81;
		ROUGHNESS = mix(ROUGHNESS, 0.91, opening);
	}
}
