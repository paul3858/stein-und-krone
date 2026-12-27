shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 ivory : source_color = vec4(0.82, 0.76, 0.62, 1.0);
uniform vec4 vein_tint : source_color = vec4(0.72, 0.55, 0.32, 1.0);
varying vec3 local_position;

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float noise3(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash3(cell).x, hash3(cell + vec3(1, 0, 0)).x, f.x);
	float b = mix(hash3(cell + vec3(0, 1, 0)).x, hash3(cell + vec3(1, 1, 0)).x, f.x);
	float c = mix(hash3(cell + vec3(0, 0, 1)).x, hash3(cell + vec3(1, 0, 1)).x, f.x);
	float d = mix(hash3(cell + vec3(0, 1, 1)).x, hash3(cell + vec3(1, 1, 1)).x, f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = local_position * 5.4;
	float cloud = noise3(p * 0.79);
	float mid = noise3(p * 2.6 + vec3(4.1, 1.2, 6.7));
	float fine = noise3(p * 7.7);
	float strata = dot(p, vec3(0.53, 0.74, 0.38)) + cloud * 1.47 + mid * 0.30 + fine * 0.085;
	float distance_to_vein = abs(fract(strata + 0.5) - 0.5);
	float aa = min(fwidth(strata), 0.12);
	float seam = 1.0 - smoothstep(0.005, 0.021 + aa, distance_to_vein);
	float halo = 1.0 - smoothstep(0.015, 0.15, distance_to_vein);
	float fork = 1.0 - smoothstep(0.008, 0.045 + aa,
		abs(fract(strata + mid * 0.20 + 0.5) - 0.5));
	fork *= halo * smoothstep(0.38, 0.70, fine);
	float mineral = clamp(seam * 0.29 + halo * 0.09 + fork * 0.18, 0.0, 0.55);
	ALBEDO = mix(ivory.rgb * (0.95 + 0.07 * cloud + 0.025 * mid), vein_tint.rgb, mineral);
	ROUGHNESS = 0.27 + 0.045 * mid + 0.055 * mineral;
	SPECULAR = 0.55;
}
