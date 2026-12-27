shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float age = 0.0;

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float width = mix(0.38, 0.88, UV.y);
	float cone = 1.0 - smoothstep(width * 0.16, width, across);
	float tip = smoothstep(0.0, 0.11, UV.y) * (1.0 - smoothstep(0.64, 1.0, UV.y));
	float grain = sin(UV.x * 27.0 + UV.y * 11.0 + age * 0.42) *
		sin(UV.y * 34.0 - UV.x * 20.0) * 0.10;
	ALBEDO = tint.rgb;
	ALPHA = cone * tip * strength * (0.82 + grain);
}
