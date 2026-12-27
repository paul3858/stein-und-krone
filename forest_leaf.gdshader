shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec4 tint : source_color = vec4(0.32, 0.59, 0.26, 1.0);
uniform float scene_visibility : hint_range(0.0, 1.0) = 1.0;
uniform float breeze : hint_range(0.0, 0.06) = 0.0;

void vertex() {
	if (breeze > 0.0) {
		vec3 anchor = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float pin = UV.y * UV.y;
		float wave = sin(TIME * 1.68 + dot(anchor, vec3(0.96, 0.54, 0.72)));
		VERTEX.x += wave * pin * breeze;
		VERTEX.z += cos(TIME * 1.37 + anchor.z * 1.8 + anchor.x) * pin * breeze * 0.59;
	}
}

void fragment() {
	if (scene_visibility < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= scene_visibility) { discard; }
	}
	float center = abs(UV.x - 0.5);
	float vein = (1.0 - smoothstep(0.008, 0.035, center)) * (1.0 - UV.y * 0.62);
	float rib = (UV.y + center * 1.29 + center * center * 1.9) * 55.0;
	float side = smoothstep(0.66, 0.99, sin(rib)) * (1.0 - smoothstep(0.34, 1.24, fwidth(rib)));
	float rim = smoothstep(0.11, 0.31, center);
	float levels = 0.82 + UV.y * 0.19 + side * 0.095 + vein * 0.22 - rim * 0.17;
	ALBEDO = tint.rgb * levels;
	ROUGHNESS = 0.63 - vein * 0.13 + rim * 0.11;
	BACKLIGHT = tint.rgb * (0.25 + UV.y * 0.15);
	EMISSION = tint.rgb * 0.033;
}
