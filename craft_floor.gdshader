shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://arena_surface.gdshaderinc"

uniform vec4 surface_tint : source_color;
uniform vec4 warm_tint : source_color;
uniform vec4 cool_tint : source_color;
uniform float visibility = 1.0;
uniform float glow = 0.6;
uniform float relief = 1.0;
uniform int room_layout = 0;
uniform int style = 0;
varying vec2 tile_position;

void vertex() {
	tile_position = VERTEX.xz;
}

float line(float width, float distance_to_line) {
	return 1.0 - smoothstep(width * 0.56, width + min(0.06, fwidth(distance_to_line)), distance_to_line);
}

void fragment() {
	if (visibility < 0.999) {
		float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (threshold >= visibility) { discard; }
	}
	vec2 p = tile_position;
	float broad = surface_noise(p * 2.64);
	float specks = surface_noise(p * 35.0) * (1.0 - smoothstep(0.012, 0.057, length(fwidth(p))));
	float near_board = max(abs(p.x), abs(p.y));
	float dressing = surface_noise(p * 0.51 + broad * 0.56);
	float outskirts = room_layout == 0 ? smoothstep(5.3, 10.1, near_board) : smoothstep(1.05, 2.92, near_board);
	float ground_shadow = 1.0 - (1.0 - smoothstep(4.20, 6.25, near_board)) * 0.31 * float(room_layout == 0);
	vec3 color = surface_tint.rgb;
	float height = (broad - 0.5) * 0.009 + specks * 0.003;
	float metallic = 0.03;
	float rough = 0.79;
	float occlusion = ground_shadow;
	if (style == 0) {
		vec2 grid = vec2(p.x / 1.27 + floor(p.y / 0.79) * 0.5, p.y / 0.79);
		vec2 edge = 0.5 - abs(fract(grid) - 0.5);
		float joint = line(0.054, min(edge.x, edge.y));
		float stone = surface_hash(floor(grid));
		float pit = smoothstep(0.47, 0.89, specks + broad * 0.19);
		float fissure = abs(sin(p.x * 2.6 + p.y * 1.44 + surface_noise(p * 2.17) * 1.75));
		float ash = smoothstep(0.55, 0.90, broad);
		color *= (0.62 + stone * 0.23 + broad * 0.16 - pit * 0.22) * (1.0 - joint * 0.32);
		color = mix(color, vec3(0.14, 0.053, 0.026), ash * 0.23);
		float soot = smoothstep(0.41, 0.83, dressing + outskirts * 0.21);
		color *= 1.0 - soot * 0.31;
		rough = mix(0.72, 0.95, soot);
		float cinder = line(0.071, fissure) * smoothstep(0.54, 0.81, surface_noise(p * 1.42)) * (1.0 - joint);
		EMISSION = warm_tint.rgb * cinder * glow * 0.29;
		height += (1.0 - joint) * 0.020 - pit * 0.010;
		occlusion *= 1.0 - joint * 0.22;
	} else if (style == 1) {
		vec2 grid = vec2(p.x + p.y, p.x - p.y) * 0.59;
		vec2 edge = 0.5 - abs(fract(grid) - 0.5);
		float joint = line(0.022, min(edge.x, edge.y));
		float trim = line(0.011, abs(min(edge.x, edge.y) - 0.065));
		float clouds = surface_noise(p * 0.98 + broad * 0.28);
		float frost = smoothstep(0.62, 0.83, clouds) * (0.31 + 0.51 * specks);
		float powder = smoothstep(0.49, 0.78, dressing + outskirts * 0.25);
		float mosaic_side = room_layout == 0 ? 6.84 : 1.81;
		float mosaic = (1.0 - smoothstep(0.21, 0.36, abs(near_board - mosaic_side))) * (1.0 - joint);
		float mosaic_line = max(line(0.019, abs(near_board - mosaic_side - 0.28)),
			line(0.019, abs(near_board - mosaic_side + 0.28)));
		float frost_edge = 1.0 - smoothstep(0.046, 0.115, min(edge.x, edge.y) + broad * 0.023);
		color *= 0.71 + surface_hash(floor(grid)) * 0.20 + broad * 0.12;
		color = mix(color, color * 0.75 + cool_tint.rgb * 0.25, frost + frost_edge * 0.25);
		color = mix(color, color * 0.51, joint * 0.72);
		color *= 1.0 + trim * 0.10;
		color *= 1.0 - mosaic * (0.18 + 0.12 * surface_hash(floor(grid))) - mosaic_line * 0.18;
		color = mix(color, color * 0.71 + vec3(0.23, 0.26, 0.28), powder * 0.38);
		rough = mix(0.44, 0.90, clamp(frost + frost_edge * 0.50 + powder * 0.29, 0.0, 1.0));
		height += (1.0 - joint) * 0.012 + frost * 0.010;
		EMISSION = cool_tint.rgb * glow * frost * 0.083;
		occlusion *= 1.0 - joint * 0.17;
	} else {
		vec2 boards = vec2(p.x * 2.15, p.y * 0.52);
		boards.y += mod(floor(boards.x), 3.0) * 0.33;
		vec2 edge = 0.5 - abs(fract(boards) - 0.5);
		float joint = line(0.026, min(edge.x, edge.y));
		vec2 timber = vec2(p.x * 67.0, p.y * 2.5);
		float grain = surface_noise(timber + broad * 2.71);
		float grain_width = 1.0 - smoothstep(0.30, 2.2, length(fwidth(timber)));
		color *= 0.72 + surface_hash(floor(boards)) * 0.22 + broad * 0.13 + grain * grain_width * 0.14;
		color *= 1.0 - joint * 0.22;
		float old_oil = smoothstep(0.50, 0.76, dressing + outskirts * 0.14);
		float grooves = surface_noise(vec2(p.x * 23.0, p.y * 0.85) + grain * 0.16);
		color *= 1.0 - (old_oil * 0.35 + grain_width * grooves * 0.08);
		float radius = length(p);
		float path = room_layout == 0 ? 6.96 : 2.11;
		float inlay = line(0.032, min(abs(radius - path), abs(radius - (path + 0.12))));
		float angle = atan(p.y, p.x);
		float dial = line(0.05, abs(radius - path - 0.23)) * smoothstep(0.74, 0.96, cos(angle * 24.0));
		float brass = max(inlay, dial * 0.75);
		color = mix(color, vec3(0.32, 0.21, 0.105) * (0.89 + broad * 0.28), brass);
		metallic = brass * 0.78;
		rough = mix(0.70 + broad * 0.11 - old_oil * 0.20, 0.39, brass);
		height += grain * grain_width * 0.004 - joint * 0.009 + brass * 0.007;
		EMISSION = warm_tint.rgb * glow * brass * 0.045;
		occlusion *= 1.0 - joint * 0.19;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metallic;
	AO = occlusion;
	AO_LIGHT_AFFECT = 0.26;
	NORMAL = relief_normal(VERTEX, NORMAL, height * relief, 0.26);
}

