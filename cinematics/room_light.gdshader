shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 beam_color : source_color = vec4(1.0);
uniform float strength = 0.08;
uniform float progress = 0.0;
uniform float variation = 0.0;
uniform int pattern = 0;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float y = clamp(local_position.y + 0.5, 0.0, 1.0);
	float end_fade = smoothstep(0.0, 0.18, y) * (1.0 - smoothstep(0.74, 1.0, y));
	float facing = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.6);
	float filaments = 0.86 + 0.09 * sin(local_position.x * 17.0 + y * 7.0 + variation);
	if (pattern == 1 || pattern == 5) {
		filaments *= 0.72 + 0.28 * sin(local_position.x * 12.0 - y * 15.0 + progress * 5.0 + variation);
	} else if (pattern == 2 || pattern == 9) {
		filaments *= 0.75 + 0.25 * sin(y * 19.0 + local_position.z * 9.0 - progress * 9.0);
	} else if (pattern == 4 || pattern == 8) {
		filaments *= 0.74 + 0.26 * cos(y * 24.0 + variation + progress * 3.0);
	}
	ALBEDO = beam_color.rgb;
	ALPHA = strength * end_fade * facing * filaments;
}
