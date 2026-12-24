shader_type spatial;
// Coral, sponges, shells and reef rock (build_coast.py). The painted colour with the grain of
// the surface over it; which grain comes from UV.x: 0 rock crust, 1 polyps, 2 brain coral,
// 3 sea fan (cut to lace), 4 shell, 5 mantle flesh. Works in the model's own metres.
render_mode cull_disabled;

varying vec3 v_at;
varying vec3 v_up;
varying flat float v_kind;

float hash(ivec3 p) {
	uvec3 q = uvec3(p + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 0xffffu) / 65535.0;
}

float vnoise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + ivec3(1, 0, 0)), f.x), mix(hash(i + ivec3(0, 1, 0)), hash(i + ivec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + ivec3(0, 0, 1)), hash(i + ivec3(1, 0, 1)), f.x), mix(hash(i + ivec3(0, 1, 1)), hash(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

// Little cups in a loose grid: 0 in the cup, 1 between.
float cups(vec3 p) {
	ivec3 c = ivec3(floor(p));
	vec3 f = fract(p) - 0.5;
	vec3 off = (vec3(hash(c), hash(c + ivec3(7, 0, 0)), hash(c + ivec3(0, 7, 0))) - 0.5) * 0.35;
	return smoothstep(0.12, 0.42, length(f - off));
}

float grain(vec3 p, float kind) {
	if (kind < 0.5) {
		return vnoise(p * 11.0) * 0.55 + vnoise(p * 31.0) * 0.45;
	}
	if (kind < 1.5) {
		return cups(p * 24.0);
	}
	if (kind < 2.5) {
		// Winding ridges: the level lines of a noise.
		float n = vnoise(p * 8.0) + 0.3 * vnoise(p * 17.0);
		return abs(sin(n * 15.0));
	}
	if (kind > 4.5) {
		return vnoise(p * 16.0);
	}
	return 0.5;
}

void vertex() {
	v_at = VERTEX;
	v_up = NORMAL;
	v_kind = floor(UV.x * 8.0);
}

void fragment() {
	float near = 1.0 - smoothstep(9.0, 26.0, length(VERTEX));
	float g = grain(v_at, v_kind);
	vec3 col = COLOR.rgb * mix(0.72, 1.18, vnoise(v_at * 2.7));
	float rough = 0.72;
	float bump = 0.0;
	if (v_kind < 0.5) {
		col *= mix(1.0, mix(0.4, 1.4, g), max(near, 0.3));
		rough = 0.9;
		bump = 1.3;
	} else if (v_kind < 1.5) {
		col *= mix(1.0, mix(0.5, 1.15, g), near);
		bump = 0.35;
	} else if (v_kind < 2.5) {
		col *= mix(0.72, mix(0.28, 1.25, g), max(near, 0.25));
		bump = 0.45;
	} else if (v_kind < 3.5) {
		// Lace: ribs that fork as they spread, tied by short staggered rungs. UV2 = angle, metres from the root.
		float out_at = max(1.0 - UV2.y, 0.05);   // glTF flips v
		float ribs = UV2.x * 26.0 * exp2(floor(log2(out_at / 0.16) + 0.5 * vnoise(vec3(UV2.x * 9.0, 0.0, 0.0)))) + 0.5 * sin(out_at * 16.0 + UV2.x * 7.0);
		float a = abs(fract(ribs) - 0.5) * 2.0;
		float b = abs(fract(out_at * 24.0 + hash(ivec3(int(floor(ribs)), 3, 1))) - 0.5) * 2.0;
		float web = max(smoothstep(0.5, 0.62, a), smoothstep(0.68, 0.8, b));
		// Far off the holes only thin the sheet out.
		if (mix(0.6, web, near) < 0.5) {
			discard;
		}
		col *= mix(0.75, 1.15, a);
	} else if (v_kind < 4.5) {
		col *= mix(0.86, 1.08, vnoise(vec3(v_at.x * 3.0, v_at.y * 34.0, v_at.z * 3.0)));
		rough = 0.34;
	} else {
		col *= mix(0.6, 1.5, smoothstep(0.35, 0.75, g));
		rough = 0.25;
	}
	ALBEDO = col;
	vec3 n = normalize(v_up);
	if (bump > 0.0 && near > 0.0) {
		float e = 0.006;
		vec3 grad = vec3(grain(v_at + vec3(e, 0.0, 0.0), v_kind), grain(v_at + vec3(0.0, e, 0.0), v_kind), grain(v_at + vec3(0.0, 0.0, e), v_kind)) - g;
		n = normalize(n - clamp(grad * 2.0, vec3(-1.0), vec3(1.0)) * bump * near);
	}
	n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = FRONT_FACING ? n : -n;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
