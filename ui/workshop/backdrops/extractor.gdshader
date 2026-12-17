shader_type canvas_item;
// Extractor backdrop: dark ashlar carved with pulsing runes, two stone
// pedestals each holding a floating crystal, a thread of violet light
// carrying motes from one to the other over a rune circle on the floor.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 AETHER = vec3(0.62, 0.48, 1.0);
const vec3 COLD = vec3(0.4, 0.5, 0.75);
const float FLOOR_Y = 0.84;

vec2 left_c() { return vec2(aspect() - 1.12, 0.5); }
vec2 right_c() { return vec2(aspect() - 0.38, 0.5); }

float sd_pedestal(vec2 p, vec2 c) {
	float d = sd_trap(p - vec2(c.x, 0.73), 0.06, 0.09, 0.11);
	d = min(d, sd_box(p, vec2(c.x, 0.6), vec2(0.085, 0.018), 0.004));
	d = min(d, sd_box(p, vec2(c.x, FLOOR_Y - 0.01), vec2(0.11, 0.014), 0.003));
	return d;
}

float bob(float phase) {
	return sin(TIME * 1.1 + phase) * 0.012;
}

float sd_crystal(vec2 p, vec2 c, float phase) {
	vec2 q = p - (c + vec2(0.0, bob(phase)));
	float spin = TIME * 0.5 + phase;
	float w = 0.035 * (0.75 + 0.25 * abs(cos(spin)));
	return sd_trap(vec2(q.x, abs(q.y) - 0.035), w, 0.0, 0.035) - 0.002;
}

float sd_occ(vec2 p) {
	return min(sd_pedestal(p, left_c()), sd_pedestal(p, right_c()));
}

// 1 pedestal stone, 2 crystal.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_occ(p), 1.0);
	float c = min(sd_crystal(p, left_c(), 0.0), sd_crystal(p, right_c(), 2.0));
	if (c < res.x) res = vec2(c, 2.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

// A rune glyph in a block: a few straight strokes picked by the block's hash.
float rune(vec2 f, float h) {
	float d = 1.0;
	d = min(d, abs(f.x - 0.5));
	if (h > 0.3) d = min(d, abs(f.y - f.x * 0.8 - 0.1));
	if (h > 0.55) d = min(d, abs(f.y - (1.0 - f.x) * 0.9));
	if (h > 0.8) d = min(d, abs(length(f - vec2(0.5, 0.35)) - 0.18));
	float inside = step(0.2, f.x) * step(f.x, 0.8) * step(0.15, f.y) * step(f.y, 0.85);
	return smoothstep(0.05, 0.02, d) * inside;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 a = left_c() + vec2(0.0, bob(0.0));
	vec2 b = right_c() + vec2(0.0, bob(2.0));
	float pulse = 0.85 + 0.15 * sin(TIME * 1.3);
	float lit = pulse * (0.7 * falloff(p, a, 3.0) + 0.7 * falloff(p, b, 3.0)) + 0.05;
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		if (sc.y < 1.5) {
			vec2 nearest = (abs(p.x - a.x) < abs(p.x - b.x)) ? a : b;
			float shade = edge_shade(sc.x, n, p, nearest);
			vec3 stone = vec3(0.16, 0.15, 0.18) * (0.6 + 0.6 * fbm(p * 30.0));
			col = stone * (0.06 + AETHER * lit * 0.8 * shade);
			col += AETHER * rim(sc.x, n, p, nearest, 0.012) * lit * 0.9;
			// A glowing inlay band on each plinth.
			float band = smoothstep(0.004, 0.0, abs(p.y - 0.7)) * step(abs(p.x - nearest.x), 0.07);
			col += AETHER * band * pulse * 0.8;
		} else {
			vec2 c = (abs(p.x - a.x) < abs(p.x - b.x)) ? a : b;
			vec2 q = p - c;
			float facet = step(0.0, q.x * cos(TIME * 0.5) + q.y * 0.3);
			vec3 cr = mix(AETHER * 0.7, AETHER * 1.5, facet) + vec3(0.3) * smoothstep(-0.006, 0.0, sc.x);
			col = cr * pulse;
		}
	} else if (p.y > FLOOR_Y) {
		vec4 fs = blocks(p * vec2(1.0, 3.0), vec2(0.24, 0.16), (a + b) * 0.5, vec3(0.12, 0.11, 0.14), vec3(0.02), 0.4, 14.0);
		col = fs.rgb * (0.05 + AETHER * lit * 0.7);
		// A rune circle on the floor, seen nearly edge-on.
		vec2 mid = vec2((a.x + b.x) * 0.5, FLOOR_Y + 0.035);
		vec2 e = (p - mid) * vec2(1.0, 9.0);
		float ring = smoothstep(0.012, 0.0, abs(length(e) - 0.34)) + smoothstep(0.01, 0.0, abs(length(e) - 0.28)) * 0.6;
		float marks = step(0.5, fract(atan(e.y, e.x) * 6.0 / TAU * 4.0 + TIME * 0.05)) * smoothstep(0.03, 0.0, abs(length(e) - 0.31));
		col += AETHER * (ring + marks * 0.5) * pulse * 0.7;
	} else {
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec2 size = vec2(0.2, 0.1);
		vec4 st = blocks(p, size, (a + b) * 0.5, vec3(0.13, 0.12, 0.15), vec3(0.02), 0.2, 16.0);
		col = st.rgb * (0.05 + (AETHER * lit + COLD * 0.04) * 0.85 * (1.0 + st.a * 0.6)) * ao;
		// Some blocks carry carved runes that glow in a slow wave.
		vec2 bb = p / size;
		bb.x += mod(floor(bb.y), 2.0) * 0.5 + (hash12(vec2(floor(bb.y), 3.0)) - 0.5) * 0.2;
		vec2 cell = floor(bb);
		float h = hash12(cell + 11.0);
		if (h > 0.72) {
			vec2 f = fract(bb);
			f.x = (f.x - 0.5) * size.x / size.y + 0.5;
			float wave = 0.5 + 0.5 * sin(TIME * 0.9 - cell.x * 0.7 + cell.y * 1.3);
			col += AETHER * rune(f, hash12(cell + 2.0)) * (0.15 + 0.6 * wave) * 0.6;
		}
	}
	// The thread of light arcing between the crystals, carrying motes.
	vec2 mid = (a + b) * 0.5 - vec2(0.0, 0.22);
	float best = 1e3;
	float best_t = 0.0;
	for (int i = 0; i < 24; i++) {
		float t0 = float(i) / 24.0;
		float t1 = float(i + 1) / 24.0;
		vec2 p0 = mix(mix(a, mid, t0), mix(mid, b, t0), t0);
		vec2 p1 = mix(mix(a, mid, t1), mix(mid, b, t1), t1);
		float d = sd_seg(p, p0, p1, 0.0);
		if (d < best) {
			best = d;
			best_t = t0;
		}
	}
	float shimmer = 0.6 + 0.4 * noise(vec2(best_t * 30.0 - TIME * 3.0, 0.0));
	col += AETHER * smoothstep(0.004, 0.0, best) * shimmer * 0.9;
	col += AETHER * smoothstep(0.03, 0.0, best) * 0.12;
	for (int k = 0; k < 3; k++) {
		float t = fract(TIME * 0.25 + float(k) / 3.0);
		vec2 m = mix(mix(a, mid, t), mix(mid, b, t), t);
		col += vec3(0.9, 0.8, 1.0) * smoothstep(0.012, 0.0, length(p - m)) * 1.2;
		col += AETHER * smoothstep(0.05, 0.0, length(p - m)) * 0.2;
	}
	col += AETHER * 0.2 * pulse * (smoothstep(0.12, 0.0, length(p - a)) + smoothstep(0.12, 0.0, length(p - b)));
	col += motes(p, vec2(aspect() - 1.5, 0.15), vec2(aspect() - 0.1, 0.84), vec2(0.0, -0.01), 0.05, 0.15, 0.0022, AETHER * 0.8);
	COLOR = finish(col, UV);
}
