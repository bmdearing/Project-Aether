shader_type canvas_item;
// Loom backdrop: a timber floor loom with patterned cloth on it, a shelf of
// bobbins, baskets of yarn, half-timbered limewash, a lantern's warm light.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 CANDLE = vec3(1.0, 0.72, 0.4);
const float FLOOR_Y = 0.86;

float lx() { return aspect() - 0.58; }
vec2 lamp_pos() { return vec2(aspect() - 1.2, 0.3); }

float sd_loom(vec2 p) {
	float x = lx();
	float d = sd_box(p, vec2(x - 0.33, 0.5), vec2(0.018, 0.36), 0.003);
	d = min(d, sd_box(p, vec2(x + 0.33, 0.5), vec2(0.018, 0.36), 0.003));
	d = min(d, sd_box(p, vec2(x, 0.16), vec2(0.36, 0.018), 0.003));
	d = min(d, sd_box(p, vec2(x, 0.62), vec2(0.34, 0.014), 0.003));
	d = min(d, sd_box(p, vec2(x, 0.74), vec2(0.34, 0.012), 0.003));
	// The beater swings a little as the shuttle passes.
	float sw = sin(TIME * 1.1) * 0.012;
	d = min(d, sd_box(p, vec2(x + sw, 0.5), vec2(0.31, 0.009), 0.002));
	// Treadles.
	d = min(d, sd_seg(p, vec2(x - 0.15, 0.84), vec2(x + 0.1, 0.82), 0.006));
	d = min(d, sd_seg(p, vec2(x - 0.15, 0.85), vec2(x + 0.1, 0.84), 0.006));
	return d;
}

float sd_shelf(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 1.38, 0.5), vec2(0.17, 0.01), 0.002);
	d = min(d, sd_box(p, vec2(r - 1.38, 0.66), vec2(0.17, 0.01), 0.002));
	return d;
}

float sd_bobbins(vec2 p) {
	float r = aspect();
	float d = 1e3;
	for (int row = 0; row < 2; row++) {
		float y = (row == 0) ? 0.465 : 0.625;
		for (int i = 0; i < 5; i++) {
			float x = r - 1.52 + float(i) * 0.068;
			d = min(d, sd_box(p, vec2(x, y), vec2(0.022, 0.026), 0.01));
		}
	}
	return d;
}

float sd_baskets(vec2 p) {
	float r = aspect();
	float d = sd_trap(p - vec2(r - 1.42, 0.8), 0.1, 0.08, 0.06);
	d = min(d, sd_trap(p - vec2(r - 1.17, 0.82), 0.07, 0.06, 0.04));
	return d;
}

float sd_beams(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r * 0.5, 0.05), vec2(r * 0.5, 0.025), 0.0);
	d = min(d, sd_box(p, vec2(r - 1.0, 0.45), vec2(0.022, 0.45), 0.0));
	d = min(d, sd_seg(p, vec2(r - 1.0, 0.3), vec2(r - 0.72, 0.075), 0.018));
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_loom(p), sd_shelf(p)), min(sd_bobbins(p), sd_baskets(p)));
}

// 1 loom timber, 2 shelf, 3 bobbin, 4 basket, 5 house beams.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_loom(p), 1.0);
	float s = sd_shelf(p);
	if (s < res.x) res = vec2(s, 2.0);
	float b = sd_bobbins(p);
	if (b < res.x) res = vec2(b, 3.0);
	float k = sd_baskets(p);
	if (k < res.x) res = vec2(k, 4.0);
	float m = sd_beams(p);
	if (m < res.x) res = vec2(m, 5.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

vec3 yarn_colour(float h) {
	if (h < 0.25) return vec3(0.55, 0.14, 0.12);
	if (h < 0.5) return vec3(0.16, 0.25, 0.45);
	if (h < 0.75) return vec3(0.5, 0.42, 0.2);
	return vec3(0.22, 0.36, 0.2);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 lp = lamp_pos();
	float fl = flicker(0.8);
	float lit = fl * 0.95 * falloff(p, lp, 1.7) + 0.08;
	vec2 sc = scene(p);
	vec3 col;
	float x = lx();
	// Warp threads and the woven cloth between the beams.
	bool in_warp = abs(p.x - x) < 0.31 && p.y > 0.175 && p.y < 0.61;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, lp);
		if (sc.y < 1.5 || sc.y > 4.5) {
			vec3 w = (abs(n.x) > abs(n.y)) ? timber(p.yx, vec3(0.3, 0.19, 0.1)) : timber(p, vec3(0.3, 0.19, 0.1));
			if (sc.y > 4.5) w *= 0.55;
			col = w * (0.07 + CANDLE * lit * 0.8 * shade);
			col += CANDLE * rim(sc.x, n, p, lp, 0.01) * lit * 0.6;
		} else if (sc.y < 2.5) {
			col = timber(p, vec3(0.28, 0.17, 0.09)) * (0.07 + CANDLE * lit * 0.8);
		} else if (sc.y < 3.5) {
			// Wound thread: fine horizontal turns in one of four dyes.
			float id = floor((p.x - aspect() + 1.56) / 0.068) + floor(p.y * 6.0) * 3.0;
			vec3 c = yarn_colour(hash12(vec2(id, 4.0)));
			float turns = 0.75 + 0.25 * sin(p.y * 900.0);
			col = c * turns * (0.08 + CANDLE * lit * 0.9 * shade);
		} else {
			float weave = 0.6 + 0.4 * sin(p.x * 300.0 + sin(p.y * 300.0) * 2.0);
			col = vec3(0.32, 0.24, 0.12) * weave * (0.07 + CANDLE * lit * 0.8 * shade);
		}
	} else if (in_warp) {
		vec3 behind = plaster(p, vec3(0.42, 0.38, 0.3)) * (0.07 + CANDLE * lit * 0.7);
		float thread = smoothstep(0.35, 0.0, abs(fract(p.x * 160.0) - 0.5) - 0.15);
		vec3 warp = vec3(0.75, 0.68, 0.55) * (0.07 + CANDLE * lit * 0.9);
		col = mix(behind * 0.7, warp, thread * 0.8);
		// Woven cloth: a red and indigo diamond twill, growing up from the beater.
		float woven_top = 0.36;
		if (p.y > woven_top + 0.13) {
			vec2 q = vec2(abs(fract((p.x - x) * 7.0) - 0.5), fract(p.y * 9.0));
			float diamond = step(abs(q.x * 2.0 - abs(q.y * 2.0 - 1.0)), 0.25);
			vec3 cloth = mix(vec3(0.5, 0.12, 0.1), vec3(0.14, 0.18, 0.38), diamond);
			float twill = 0.8 + 0.2 * sin((p.x + p.y) * 700.0);
			col = cloth * twill * (0.08 + CANDLE * lit * 0.9);
		}
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, lp);
		vec3 boards = timber(vec2(p.x, p.y * 0.3), vec3(0.22, 0.14, 0.08));
		float seam = smoothstep(0.0, 0.004, abs(fract(p.x / 0.25) - 0.5) * 0.25 - 0.002);
		col = boards * seam * (0.07 + CANDLE * lit * 0.85 * sh);
	} else {
		float sh = soft_shadow(p, lp);
		float ao = mix(0.45, 1.0, smoothstep(0.0, 0.05, sc.x));
		col = plaster(p, vec3(0.44, 0.4, 0.31)) * (0.07 + CANDLE * lit * 0.85 * sh) * ao;
	}
	// The shuttle running across the shed, the lantern, drifting lint.
	float sx = x + sin(TIME * 0.55) * 0.27;
	float shuttle = sd_box(p, vec2(sx, 0.47), vec2(0.04, 0.008), 0.006);
	col = mix(col, vec3(0.35, 0.22, 0.1) * (0.2 + CANDLE * lit), smoothstep(0.002, -0.001, shuttle));
	float lantern = sd_box(p, lp, vec2(0.022, 0.032), 0.006);
	col = mix(col, vec3(0.08), smoothstep(0.002, -0.001, lantern));
	col += CANDLE * 1.4 * fl * smoothstep(0.004, -0.006, sd_box(p, lp, vec2(0.012, 0.02), 0.004));
	col += CANDLE * 0.2 * fl * smoothstep(0.08, 0.0, length(p - lp));
	col += motes(p, vec2(aspect() - 1.6, 0.1), vec2(aspect() - 0.1, 0.86), vec2(0.003, 0.006), 0.045, 0.18, 0.0024, vec3(0.9, 0.85, 0.75) * 0.5) * (0.4 + lit);
	COLOR = finish(col, UV);
}
