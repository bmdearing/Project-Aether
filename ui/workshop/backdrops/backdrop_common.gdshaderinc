// Shared parts of the station backdrops: noise, signed distance shapes,
// surface textures, sparks and the final tone/vignette/opacity.
// Scene units: y 0 (top) to 1 (bottom), x 0 to aspect().

uniform vec2 rect_size = vec2(1440.0, 860.0);
uniform float exposure = 1.5;
// How much of the scene shows over the panel; low keeps the menu readable.
uniform float opacity : hint_range(0.0, 1.0) = 0.45;

float aspect() {
	return rect_size.x / rect_size.y;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// --- shapes -----------------------------------------------------------------

float sd_box(vec2 p, vec2 c, vec2 h, float r) {
	vec2 d = abs(p - c) - h + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float sd_seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float sd_circle(vec2 p, vec2 c, float r) {
	return length(p - c) - r;
}

float sd_ring(vec2 p, vec2 c, float r, float w) {
	return abs(length(p - c) - r) - w;
}

// r1: half width where p.y < 0 (the top, y runs down), r2: at p.y > 0.
float sd_trap(vec2 p, float r1, float r2, float he) {
	vec2 k1 = vec2(r2, he);
	vec2 k2 = vec2(r2 - r1, 2.0 * he);
	p.x = abs(p.x);
	vec2 ca = vec2(p.x - min(p.x, (p.y < 0.0) ? r1 : r2), abs(p.y) - he);
	vec2 cb = p - k1 + k2 * clamp(dot(k1 - p, k2) / dot(k2, k2), 0.0, 1.0);
	float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
	return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// --- light ------------------------------------------------------------------

float falloff(vec2 p, vec2 at, float reach) {
	float d = length(p - at);
	return 1.0 / (1.0 + pow(d * reach, 2.0));
}

float flicker(float speed) {
	return 0.86 + 0.1 * noise(vec2(TIME * 3.1 * speed, 0.0)) + 0.06 * noise(vec2(TIME * 11.0 * speed, 4.0));
}

// Light on a shape near its edge facing the light (n points outward).
float rim(float d, vec2 n, vec2 p, vec2 light, float width) {
	return smoothstep(-width, 0.0, d) * max(dot(n, normalize(light - p)), 0.0);
}

// --- surfaces ---------------------------------------------------------------

// Coursed blocks (stone or brick): albedo in rgb, bevel light (-1 to 1) in a.
vec4 blocks(vec2 p, vec2 size, vec2 light, vec3 tint, vec3 mortar_col, float jitter, float grain) {
	vec2 b = p / size;
	b.x += mod(floor(b.y), 2.0) * 0.5 + (hash12(vec2(floor(b.y), 3.0)) - 0.5) * jitter;
	vec2 cell = floor(b);
	vec2 f = fract(b);
	vec2 edge = vec2(min(f.x, 1.0 - f.x) * size.x / size.y, min(f.y, 1.0 - f.y)) + (fbm3(p * 60.0) - 0.5) * 0.07;
	float mortar = smoothstep(0.03, 0.1, min(edge.x, edge.y));
	vec2 n = vec2(smoothstep(0.25, 0.0, edge.x) * sign(f.x - 0.5), smoothstep(0.3, 0.0, edge.y) * sign(f.y - 0.5));
	float bevel = dot(n, normalize(light - p)) * mortar;
	float tone = 0.7 + 0.6 * hash12(cell);
	vec3 face = tint * tone * (0.65 + 0.7 * fbm(p * grain + cell));
	return vec4(mix(mortar_col, face, mortar), bevel);
}

// Vertical boards with grain, dark gaps and nail heads.
vec3 planks(vec2 p, float width, vec3 tint) {
	float u = p.x / width;
	float board = floor(u);
	float f = fract(u);
	float gap = smoothstep(0.0, 0.03, min(f, 1.0 - f));
	float g = fbm(vec2(p.x * 30.0 + board * 7.0, p.y * 3.0));
	float streak = 0.5 + 0.5 * sin(p.x * 220.0 + g * 9.0 + board);
	vec3 wood = tint * (0.6 + 0.45 * g + 0.15 * streak) * (0.8 + 0.4 * hash12(vec2(board, 1.0)));
	float nail_y = fract(p.y / 0.28 + hash12(vec2(board, 2.0)));
	float nail = smoothstep(0.006, 0.003, length(vec2((f - 0.5) * width, (nail_y - 0.5) * 0.28)));
	return wood * gap * (1.0 - nail * 0.5) + nail * vec3(0.05);
}

// Limewash or plaster: patchy tone, faint cracks, grime toward the floor.
vec3 plaster(vec2 p, vec3 tint) {
	float blotch = fbm(p * 5.0);
	float fine = fbm(p * 60.0);
	float crack = smoothstep(0.005, 0.0, abs(fbm3(p * 9.0 + 3.0) - 0.5)) * smoothstep(0.62, 0.75, fbm3(p * 3.0)) * 0.5;
	vec3 c = tint * (0.75 + 0.35 * blotch) * (0.9 + 0.2 * fine);
	c *= mix(1.0, 0.55, smoothstep(0.55, 0.95, p.y));
	return c * (1.0 - crack * 0.6);
}

// Wood grain along x (horizontal beams, shelves, tubs).
vec3 timber(vec2 p, vec3 tint) {
	float g = fbm(vec2(p.x * 5.0, p.y * 140.0));
	return tint * (0.55 + 0.6 * g);
}

// --- motes ------------------------------------------------------------------

// Small glowing points drifting through a box: dir.y < 0 rises.
vec3 motes(vec2 p, vec2 area_min, vec2 area_max, vec2 dir, float cell, float density, float radius, vec3 col) {
	vec3 acc = vec3(0.0);
	if (p.x < area_min.x || p.x > area_max.x || p.y < area_min.y || p.y > area_max.y) return acc;
	for (int layer = 0; layer < 2; layer++) {
		float lf = float(layer);
		vec2 q = p - dir * TIME * (1.0 + lf * 0.4) + vec2(sin(p.y * 9.0 + TIME * 0.7 + lf) * 0.01, 0.0);
		float s = cell * (1.0 + lf * 0.5);
		vec2 id = floor(q / s);
		vec2 local = fract(q / s) - 0.5;
		float h = hash12(id + lf * 31.0);
		if (h > 1.0 - density) {
			vec2 at = vec2(hash12(id + 7.0), hash12(id + 13.0)) - 0.5;
			float d = length((local - at * 0.7) * s);
			float tw = 0.6 + 0.4 * sin(TIME * 5.0 + h * 40.0);
			acc += col * smoothstep(radius, 0.0, d) * tw;
		}
	}
	vec2 mid = (area_min + area_max) * 0.5;
	vec2 extent = (area_max - area_min) * 0.5;
	vec2 e = 1.0 - smoothstep(0.6, 1.0, abs(p - mid) / extent);
	return acc * e.x * e.y;
}

// A dusty beam of light from a window, falling along dir.
float shaft(vec2 p, vec2 from, vec2 dir, float width, float reach) {
	vec2 d = normalize(dir);
	vec2 rel = p - from;
	float along = dot(rel, d);
	float across = abs(dot(rel, vec2(-d.y, d.x)));
	float dust = 0.5 + fbm3(p * 7.0 + vec2(TIME * 0.02, -TIME * 0.015));
	return smoothstep(width, width * 0.4, across) * smoothstep(0.0, 0.05, along) * smoothstep(reach, reach * 0.1, along) * dust;
}

// --- finish -----------------------------------------------------------------

vec4 finish(vec3 col, vec2 uv) {
	col = vec3(1.0) - exp(-col * exposure);
	vec2 v = uv - 0.5;
	col *= 1.0 - dot(v, v) * 1.1;
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.7, uv.x));
	return vec4(col, opacity);
}

// Diffuse shade from a shape's outline normal, flat deep inside the shape
// (a signed distance normal means nothing far from the edge).
float edge_shade(float d, vec2 n, vec2 p, vec2 light) {
	return mix(0.75, max(dot(n, normalize(light - p)) * 0.5 + 0.6, 0.0), smoothstep(-0.03, 0.0, d));
}
