shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D surface_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 dark_stone : source_color = vec4(0.055, 0.048, 0.040, 1.0);
uniform vec4 pale_stone : source_color = vec4(0.32, 0.26, 0.18, 1.0);
varying vec3 world_position;
varying vec3 world_normal;
varying float cavity_light;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	cavity_light = COLOR.r;
}

void fragment() {
	// Each plane is projected along a geological face. Mipmaps keep the fine
	// grains stable as the camera travels past the wall.
	vec3 p = world_position * 0.19;
	vec3 weights = pow(abs(normalize(world_normal)), vec3(5.0));
	weights /= max(dot(weights, vec3(1.0)), 0.0001);
	vec4 data = texture(surface_data, p.zy) * weights.x
		+ texture(surface_data, p.xz) * weights.y
		+ texture(surface_data, p.xy) * weights.z;
	// A second, differently scaled mineral field breaks up the tile period.
	vec3 q = p * 0.317 + vec3(0.13, 0.27, 0.47);
	vec4 broad_data = texture(surface_data, q.zy) * weights.x
		+ texture(surface_data, q.xz) * weights.y
		+ texture(surface_data, q.xy) * weights.z;
	float macro = sin(dot(world_position, vec3(0.42, 0.71, 0.33))
		+ sin(world_position.x * 0.27 - world_position.y * 0.19)) * 0.035;
	float tone = clamp(mix(data.r, broad_data.r, 0.26) + macro, 0.0, 1.0);
	ALBEDO = mix(dark_stone.rgb, pale_stone.rgb, tone)
		* (1.0 - data.g * 0.30 - broad_data.g * 0.08) * mix(0.68, 1.0, cavity_light);
	ROUGHNESS = clamp(data.a + 0.12, 0.55, 0.98);
	SPECULAR = 0.34;

	// Height derivatives produce a small view-independent normal perturbation.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 across = cross(dy, NORMAL);
	vec3 along = cross(NORMAL, dx);
	float determinant = dot(dx, across);
	float h = (data.b * 0.78 + broad_data.b * 0.22) * 0.032;
	vec3 gradient = (across * dFdx(h) + along * dFdy(h)) * sign(determinant);
	NORMAL = normalize(NORMAL - clamp(gradient / max(abs(determinant), 0.00001), vec3(-0.43), vec3(0.43)));
}
