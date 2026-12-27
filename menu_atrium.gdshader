shader_type canvas_item;
render_mode unshaded;

uniform sampler2D hall : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 crop = vec2(1.0);
uniform float entrance : hint_range(0.0, 1.0) = 1.0;
uniform vec2 drift = vec2(0.0);
uniform bool animate = true;
uniform float light_amount : hint_range(0.0, 1.0) = 1.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 anchored = (UV - vec2(0.5, 0.32)) * crop;
	float push = animate ? (1.0 - entrance) * 0.05 : 0.0;
	vec2 point = anchored * (0.984 - push) + vec2(0.5, 0.32) + drift;
	vec3 stone = texture(hall, point).rgb;
	float vignette = smoothstep(0.29, 0.75, length((UV - vec2(0.5, 0.36)) * vec2(0.88, 0.90)));
	stone *= 1.0 - vignette * 0.42;
	float halo = 1.0 - smoothstep(0.035, 0.23, length((point - vec2(0.5, 0.27)) * vec2(1.0, 0.75)));
	float radiance = (0.013 + 0.022 * entrance) * light_amount * halo;
	stone += vec3(1.0, 0.69, 0.34) * radiance * (0.4 + stone.r);
	stone *= mix(0.68, 1.0, entrance);
	stone *= 1.0 - dim * 0.68;
	stone += vec3(0.025, 0.045, 0.049) * (0.36 + vignette * 0.44);
	COLOR = vec4(stone, 1.0);
}
