// Normals and soft shadows for a backdrop. Include after defining
// vec2 scene(vec2 p) (distance, material) and float sd_occ(vec2 p) (casters).

vec2 normal_at(vec2 p) {
	vec2 e = vec2(0.0015, 0.0);
	return normalize(vec2(scene(p + e.xy).x - scene(p - e.xy).x, scene(p + e.yx).x - scene(p - e.yx).x));
}

float soft_shadow(vec2 p, vec2 light) {
	vec2 dir = light - p;
	float dist = length(dir);
	dir /= dist;
	float res = 1.0;
	float t = 0.01;
	for (int i = 0; i < 24; i++) {
		if (t >= dist - 0.02) break;
		float h = sd_occ(p + dir * t);
		res = min(res, 9.0 * h / t);
		if (res < 0.01) break;
		t += clamp(h, 0.006, 0.08);
	}
	return clamp(res, 0.0, 1.0);
}
