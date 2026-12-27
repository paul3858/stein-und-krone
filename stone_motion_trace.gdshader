shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform vec4 tint : source_color = vec4(0.9, 0.67, 0.35, 1.0);
uniform float phase : hint_range(0.0, 1.0);
uniform float energy = 0.32;

void fragment() {
	float along = UV.x;
	float center = UV.y - 0.5;
	float strand = exp(-abs(center - sin(UV.x * 8.0) * 0.075) * 17.0);
	float second = exp(-abs(center + sin(UV.x * 13.0) * 0.16) * 27.0) * 0.24;
	float head = smoothstep(phase - 0.54, phase - 0.12, along) *
		(1.0 - smoothstep(phase - 0.022, phase + 0.052, along));
	float margin = smoothstep(0.0, 0.13, along) * (1.0 - smoothstep(0.83, 1.0, along));
	ALBEDO = tint.rgb;
	ALPHA = (strand + second) * head * margin * energy;
}
