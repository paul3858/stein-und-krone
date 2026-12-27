float surface_hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float surface_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(surface_hash(cell), surface_hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(surface_hash(cell + vec2(0.0, 1.0)), surface_hash(cell + vec2(1.0)), blend.x), blend.y);
}

vec3 relief_normal(vec3 position, vec3 normal, float height, float limit) {
	vec3 tangent = dFdx(position);
	vec3 bitangent = dFdy(position);
	vec3 across = cross(bitangent, normal);
	vec3 along = cross(normal, tangent);
	float area = dot(tangent, across);
	vec3 slope = (across * dFdx(height) + along * dFdy(height)) * sign(area) / max(abs(area), 0.00001);
	return normalize(normal - clamp(slope, vec3(-limit), vec3(limit)));
}
