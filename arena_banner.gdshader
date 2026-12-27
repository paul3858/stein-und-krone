shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://arena_surface.gdshaderinc"

uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fabric : source_color = vec4(0.10, 0.18, 0.19, 1.0);
uniform vec4 thread : source_color = vec4(0.60, 0.46, 0.26, 1.0);

void vertex() {
	VERTEX.z += sin(UV.x * 26.0 + UV.y * 1.1) * (0.023 + UV.y * 0.022);
}

void fragment() {
	if (opacity < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= opacity) { discard; }
	}
	vec2 p = UV - vec2(0.50, 0.47);
	float point = min(abs(p.x), abs(abs(p.x) - 0.195));
	float crown_top = 0.033 - point * 0.55;
	float crown = (1.0 - smoothstep(0.207, 0.220, abs(p.x))) * smoothstep(-0.027, -0.020, -p.y);
	crown *= 1.0 - smoothstep(crown_top, crown_top + 0.005, -p.y);
	float base = (1.0 - smoothstep(0.207, 0.219, abs(p.x))) * (1.0 - smoothstep(0.003, 0.007, abs(p.y - 0.039)));
	float border = abs(abs(p.x) - 0.428);
	float stitching = (1.0 - smoothstep(0.003, 0.012, border)) * smoothstep(0.7, 0.9, fract(UV.y * 129.0) + 0.47);
	float fibre = sin(UV.x * 971.0) * sin(UV.y * 1397.0) * (1.0 - smoothstep(0.003, 0.018, length(fwidth(UV))));
	float colour = surface_noise(UV * vec2(11.0, 20.0));
	float embroidery = max(max(crown, base), stitching * 0.75);
	ALBEDO = mix(fabric.rgb, thread.rgb * 0.58, embroidery * 0.83) * (0.82 + colour * 0.27 + fibre * 0.055);
	NORMAL = relief_normal(VERTEX, NORMAL, sin(UV.x * 26.0 + UV.y) * 0.030 + fibre * 0.0007, 0.25);
	ROUGHNESS = mix(0.94, 0.66, embroidery);
	SPECULAR = 0.29;
}
