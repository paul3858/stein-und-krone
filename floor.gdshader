shader_type spatial;
render_mode diffuse_burley;

uniform vec4 outer_color : source_color = vec4(0.07, 0.10, 0.12, 1.0);
uniform vec4 inner_color : source_color = vec4(0.20, 0.25, 0.27, 1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float distance_from_board = length(p);
	float center = exp(-distance_from_board * distance_from_board * 23.0);
	float grain = sin(p.x * 1200.0 + sin(p.y * 530.0)) * sin(p.y * 1150.0);
	vec2 seam = abs(fract((UV - vec2(0.5)) * 14.0 + 0.5) - 0.5);
	float slab = mix(0.89, 1.0, smoothstep(0.002, 0.010, min(seam.x, seam.y)));
	ALBEDO = mix(outer_color.rgb, inner_color.rgb, center) * slab * (1.0 + grain * 0.028);
	EMISSION = outer_color.rgb * mix(0.17, 0.055, center);
	ROUGHNESS = 0.64 + grain * 0.019;
	SPECULAR = 0.39;
}
