shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform vec4 edge_color : source_color = vec4(0.7, 0.5, 0.3, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.65;
uniform float metalness : hint_range(0.0, 1.0) = 0.0;
uniform float front : hint_range(0.0, 1.1) = 0.0;
uniform float back : hint_range(-0.1, 1.0) = -0.1;
uniform float light_gain : hint_range(0.0, 2.0) = 0.0;
varying float leading;

void vertex() {
	// Geometry rises from the floor as the material front advances. UV.x stores
	// its activation time, UV.y the exposed finish of each facet or fibre.
	float rise = smoothstep(-0.012, 0.038, front - UV.x);
	float settle = smoothstep(-0.025, 0.025, UV.x - back);
	VERTEX.y = mix(-0.035, VERTEX.y, rise * settle);
	leading = 1.0 - smoothstep(0.0, 0.16, abs(front - UV.x));
}

void fragment() {
	if (UV.x > front || UV.x < back) {
		discard;
	}
	float exposed = clamp(UV.y, 0.0, 1.0);
	ALBEDO = mix(base_color.rgb, edge_color.rgb, exposed * 0.66);
	ROUGHNESS = clamp(roughness + (0.5 - exposed) * 0.14, 0.04, 1.0);
	METALLIC = metalness;
	EMISSION = edge_color.rgb * light_gain * exposed * (0.12 + 0.88 * leading);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
