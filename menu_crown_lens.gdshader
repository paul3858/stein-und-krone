shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D board : source_color, filter_linear, repeat_disable;
uniform vec4 bezel_tint : source_color = vec4(0.65, 0.46, 0.24, 1.0);
uniform float opening : hint_range(0.0, 1.0) = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float light_amount : hint_range(0.0, 1.0) = 1.0;
uniform float attention : hint_range(0.0, 1.0) = 0.0;
uniform float impact : hint_range(0.0, 1.0) = 1.0;
uniform bool ready = false;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float radius = length(p);
	float edge_width = max(length(fwidth(p)) * 0.8, 0.003);
	float cut = 1.0 - smoothstep(0.976 - edge_width, 0.976 + edge_width, radius);
	float shade = smoothstep(0.64, 0.98, radius);
	vec3 enamel = vec3(0.031, 0.064, 0.078);
	vec3 image = ready ? texture(board, UV).rgb : enamel;
	vec3 color = mix(enamel, image * (1.0 - shade * 0.32), 0.52 + reveal * 0.48);
	float catchlight = pow(max(0.0, dot(normalize(p + vec2(0.001)), normalize(vec2(-0.51, -0.84)))), 7.0);
	float silver = exp(-pow(abs(radius - 0.938) * 112.0, 2.0)) * catchlight;
	color += bezel_tint.rgb * silver * 0.24 * light_amount;
	float glass_rim = exp(-pow(abs(radius - 0.959) * 72.0, 2.0));
	color += bezel_tint.rgb * glass_rim * (0.17 + attention * 0.32);
	float sheen = exp(-pow(abs(radius - (0.82 + impact * 0.14)) * 92.0, 2.0));
	float travel = dot(normalize(p + vec2(0.001)), vec2(cos(impact * 5.1), sin(impact * 5.1)));
	float trail = smoothstep(0.08, 0.93, travel) * (1.0 - smoothstep(0.16, 1.0, impact));
	color += bezel_tint.rgb * sheen * trail * (0.23 + light_amount * 0.32);
	ALBEDO = color;
	ALPHA = cut * opening;
}

