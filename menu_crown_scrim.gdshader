shader_type canvas_item;
render_mode unshaded;

uniform float above : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - 0.5;
	float rim = smoothstep(0.28, 0.69, length(centered * vec2(0.90, 0.76)));
	float floor_fade = smoothstep(0.42, 0.89, UV.y) * (1.0 - above);
	float softness = 0.11 + rim * 0.35 + floor_fade * 0.69;
	COLOR = vec4(vec3(0.034, 0.054, 0.065), clamp(softness, 0.0, 0.92));
}

