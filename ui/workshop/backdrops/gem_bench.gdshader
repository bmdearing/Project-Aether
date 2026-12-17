shader_type canvas_item;
// Gem Bench backdrop: dark panelled walls, a bench with a spinning lapidary
// wheel, a crystal cluster under a magnifier lamp throwing coloured light.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 LAMP = vec3(0.85, 0.9, 1.0);
const vec3 GEM = vec3(0.72, 0.5, 1.0);
const float BENCH_Y = 0.72;
const float FLOOR_Y = 0.88;

vec2 lamp_pos() { return vec2(aspect() - 0.5, 0.36); }
vec2 wheel_c() { return vec2(aspect() - 0.98, 0.6); }
vec2 gem_c() { return vec2(aspect() - 0.42, 0.66); }

float sd_bench(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 0.7, BENCH_Y + 0.02), vec2(0.62, 0.022), 0.004);
	d = min(d, sd_box(p, vec2(r - 1.25, 0.81), vec2(0.025, 0.07), 0.002));
	d = min(d, sd_box(p, vec2(r - 0.15, 0.81), vec2(0.025, 0.07), 0.002));
	return d;
}

float sd_wheel_stand(vec2 p) {
	vec2 c = wheel_c();
	float d = sd_box(p, vec2(c.x, BENCH_Y - 0.02), vec2(0.07, 0.02), 0.004);
	d = min(d, sd_seg(p, c, vec2(c.x, BENCH_Y - 0.03), 0.01));
	return d;
}

float sd_wheel(vec2 p) {
	return sd_circle(p, wheel_c(), 0.1);
}

float sd_lamp(vec2 p) {
	float r = aspect();
	vec2 lp = lamp_pos();
	float d = sd_box(p, vec2(r - 0.2, BENCH_Y - 0.01), vec2(0.04, 0.012), 0.004);
	d = min(d, sd_seg(p, vec2(r - 0.2, BENCH_Y - 0.02), vec2(r - 0.26, 0.38), 0.006));
	d = min(d, sd_seg(p, vec2(r - 0.26, 0.38), lp + vec2(0.06, 0.0), 0.006));
	d = min(d, sd_ring(p, lp, 0.055, 0.007));
	return d;
}

float sd_crystals(vec2 p) {
	vec2 c = gem_c();
	float d = 1e3;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float x = c.x + (fi - 2.0) * 0.035 + (hash12(vec2(fi, 1.0)) - 0.5) * 0.02;
		float h = 0.05 + 0.06 * hash12(vec2(fi, 3.0)) + (2.0 - abs(fi - 2.0)) * 0.025;
		float lean = (fi - 2.0) * 0.012;
		vec2 q = p - vec2(x, BENCH_Y - h * 0.5);
		q.x -= lean * (q.y / h);
		d = min(d, sd_trap(q, 0.002, 0.016, h * 0.5));
	}
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_bench(p), sd_wheel_stand(p)), min(sd_wheel(p), sd_crystals(p)));
}

// 1 bench wood, 2 iron, 3 wheel, 4 crystal.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_bench(p), 1.0);
	float s = min(sd_wheel_stand(p), sd_lamp(p));
	if (s < res.x) res = vec2(s, 2.0);
	float w = sd_wheel(p);
	if (w < res.x) res = vec2(w, 3.0);
	float c = sd_crystals(p);
	if (c < res.x) res = vec2(c, 4.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 lp = lamp_pos();
	float lit = 1.0 * falloff(p, lp, 2.4) + 0.05;
	float glow = 0.45 * falloff(p, gem_c() - vec2(0.0, 0.05), 5.0) * (0.85 + 0.15 * sin(TIME * 1.7));
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, lp);
		if (sc.y < 1.5) {
			col = timber(p, vec3(0.22, 0.12, 0.07)) * (0.06 + LAMP * lit * 0.8 * shade + GEM * glow * 0.6);
			col += LAMP * rim(sc.x, n, p, lp, 0.008) * lit * 0.5;
		} else if (sc.y < 2.5) {
			col = vec3(0.13, 0.12, 0.12) * (0.06 + LAMP * lit * 0.6 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.012) * lit * 0.9;
		} else if (sc.y < 3.5) {
			// A spinning stone wheel: radial streaks turn, a polished brass hub.
			vec2 q = p - wheel_c();
			float a = atan(q.y, q.x) + TIME * 3.0;
			float streak = 0.75 + 0.25 * sin(a * 9.0 + length(q) * 60.0);
			vec3 stone = vec3(0.3, 0.29, 0.27) * streak * (0.8 + 0.3 * fbm(q * 50.0));
			stone = mix(stone, vec3(0.55, 0.4, 0.16), smoothstep(0.022, 0.018, length(q)));
			col = stone * (0.07 + LAMP * lit * 0.8 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.01) * lit * 0.6;
		} else {
			// Crystals: violet body, a bright facet line, glowing core.
			vec2 q = p - gem_c();
			float facet = 0.5 + 0.5 * sin(q.x * 220.0 + q.y * 90.0);
			vec3 c = mix(GEM * 0.35, GEM * 1.2, facet) * (0.4 + LAMP * lit * 0.9);
			c += GEM * glow * 1.4;
			c += vec3(1.0) * rim(sc.x, n, p, lp, 0.005) * lit * 1.2;
			col = c;
		}
	} else if (p.y > FLOOR_Y) {
		col = timber(vec2(p.x, p.y * 0.3), vec3(0.14, 0.09, 0.06)) * (0.05 + LAMP * lit * 0.5);
	} else {
		float sh = soft_shadow(p, lp);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		// Dark panelling: raised fields between rails and stiles.
		vec3 wood = vec3(0.17, 0.09, 0.06) * (0.6 + 0.5 * fbm(vec2(p.x * 40.0, p.y * 4.0)));
		vec2 cell = vec2(0.24, 0.3);
		vec2 f = fract(p / cell);
		vec2 e = min(f, 1.0 - f) * cell;
		float field = smoothstep(0.018, 0.026, min(e.x, e.y));
		float bevel = smoothstep(0.012, 0.022, min(e.x, e.y)) - field;
		vec3 wall = wood * mix(0.7, 1.0, field) + LAMP * bevel * 0.02;
		// Coloured caustics thrown by the crystals, drifting slowly.
		vec2 cq = (p - gem_c()) * 6.0 + vec2(TIME * 0.05, 0.0);
		float caus = pow(abs(sin(cq.x * 3.0 + sin(cq.y * 4.0 + TIME * 0.3) * 1.5) * sin(cq.y * 3.5 + sin(cq.x * 2.0) * 1.2)), 6.0);
		vec3 tint = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + cq.x * 0.6 + TIME * 0.2);
		float reach = smoothstep(0.55, 0.1, length(p - gem_c()));
		col = wall * (0.06 + LAMP * lit * 0.8 * sh) * ao + tint * caus * reach * 0.12 + GEM * glow * 0.15;
	}
	// The lens: a cold glint and the lamp bulb above it.
	float lens = sd_circle(p, lamp_pos(), 0.048);
	col = mix(col, col * 1.4 + LAMP * 0.08, smoothstep(0.002, -0.002, lens));
	col += LAMP * 0.6 * smoothstep(0.02, 0.0, length(p - lamp_pos() - vec2(-0.02, -0.02)));
	// Loose gems glinting on the bench.
	col += motes(p, vec2(aspect() - 1.2, BENCH_Y - 0.01), vec2(aspect() - 0.2, BENCH_Y + 0.005), vec2(0.0), 0.03, 0.4, 0.0025, mix(GEM, LAMP, 0.4) * 1.5);
	col += motes(p, gem_c() - vec2(0.2, 0.25), gem_c() + vec2(0.2, 0.0), vec2(0.0, -0.004), 0.04, 0.2, 0.002, GEM);
	COLOR = finish(col, UV);
}
