shader_type canvas_item;
// Tannery backdrop: plank walls, hides stretched on frames, tanning vats,
// herbs drying from a beam, dusty daylight through a high window.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 SUN = vec3(1.0, 0.86, 0.62);
const float FLOOR_Y = 0.86;

vec2 window_pos() { return vec2(aspect() - 0.22, 0.16); }

float sd_frames(vec2 p) {
	float r = aspect();
	float d = 1e3;
	for (int i = 0; i < 2; i++) {
		float x = r - 1.2 + float(i) * 0.42;
		d = min(d, sd_seg(p, vec2(x - 0.17, 0.2), vec2(x - 0.17, 0.86), 0.009));
		d = min(d, sd_seg(p, vec2(x + 0.17, 0.2), vec2(x + 0.17, 0.86), 0.009));
		d = min(d, sd_seg(p, vec2(x - 0.19, 0.22), vec2(x + 0.19, 0.22), 0.008));
		d = min(d, sd_seg(p, vec2(x - 0.19, 0.74), vec2(x + 0.19, 0.74), 0.008));
	}
	// The herb beam.
	d = min(d, sd_box(p, vec2(r - 0.9, 0.07), vec2(0.75, 0.02), 0.004));
	return d;
}

float sd_hide(vec2 p, float x, float seed) {
	vec2 q = p - vec2(x, 0.48);
	float wob = (noise(vec2(atan(q.y, q.x) * 3.0, seed)) - 0.5) * 0.04;
	float body = sd_box(p, vec2(x, 0.48), vec2(0.1, 0.17), 0.06) + wob;
	// Leg lobes reaching for the lacing.
	for (int k = 0; k < 4; k++) {
		float sx = (k % 2 == 0) ? -1.0 : 1.0;
		float sy = (k < 2) ? -1.0 : 1.0;
		body = smin(body, sd_seg(p, vec2(x + sx * 0.06, 0.48 + sy * 0.1), vec2(x + sx * 0.15, 0.48 + sy * 0.22), 0.018), 0.04);
	}
	return body;
}

float sd_hides(vec2 p) {
	float r = aspect();
	return min(sd_hide(p, r - 1.2, 1.0), sd_hide(p, r - 0.78, 7.0));
}

float sd_vats(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 0.28, 0.78), vec2(0.13, 0.08), 0.02);
	d = min(d, sd_box(p, vec2(r - 1.55, 0.8), vec2(0.1, 0.06), 0.02));
	return d;
}

float sd_herbs(vec2 p) {
	float r = aspect();
	float d = 1e3;
	for (int i = 0; i < 5; i++) {
		float x = r - 1.5 + float(i) * 0.2 + (hash12(vec2(float(i), 2.0)) - 0.5) * 0.05;
		float len = 0.1 + 0.06 * hash12(vec2(float(i), 5.0));
		d = min(d, sd_seg(p, vec2(x, 0.09), vec2(x, 0.09 + len * 0.3), 0.003));
		d = min(d, sd_trap(p - vec2(x, 0.09 + len * 0.65), 0.012, 0.035, len * 0.35) + (noise(p * 120.0) - 0.5) * 0.01);
	}
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_frames(p), sd_hides(p)), min(sd_vats(p), sd_herbs(p)));
}

// 1 frames/beam, 2 hide, 3 vat, 4 herbs.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_frames(p), 1.0);
	float h = sd_hides(p);
	if (h < res.x) res = vec2(h, 2.0);
	float v = sd_vats(p);
	if (v < res.x) res = vec2(v, 3.0);
	float g = sd_herbs(p);
	if (g < res.x) res = vec2(g, 4.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 win = window_pos();
	vec2 sun_dir = normalize(vec2(-0.75, 1.0));
	vec2 sun_from = win + sun_dir * 0.05;
	float beam = shaft(p, win, sun_dir, 0.11, 1.2);
	float room = 0.65 * falloff(p, win + vec2(-0.3, 0.4), 1.5);
	float lit = room + beam * 0.5;
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, sun_from);
		if (sc.y < 1.5) {
			vec3 w = (abs(n.x) > abs(n.y)) ? timber(p.yx, vec3(0.28, 0.17, 0.09)) : timber(p, vec3(0.28, 0.17, 0.09));
			col = w * (0.07 + SUN * lit * 0.8 * shade);
		} else if (sc.y < 2.5) {
			// Scraped hide: pale flesh side, darker toward the edges, veins.
			float edge = smoothstep(-0.05, 0.0, sc.x);
			vec3 hide = mix(vec3(0.5, 0.36, 0.22), vec3(0.3, 0.18, 0.1), edge) * (0.75 + 0.4 * fbm(p * 25.0));
			float vein = smoothstep(0.02, 0.0, abs(fbm3(p * 12.0) - 0.5)) * 0.25;
			col = hide * (1.0 - vein) * (0.08 + SUN * lit * 0.85 * shade);
			col += SUN * rim(sc.x, n, p, sun_from, 0.01) * lit * 0.4;
		} else if (sc.y < 3.5) {
			vec3 staves = planks(p, 0.03, vec3(0.3, 0.18, 0.09));
			float hoop = step(abs(fract(p.y * 18.0) - 0.5), 0.06) * 0.6;
			col = mix(staves, vec3(0.1), hoop) * (0.07 + SUN * lit * 0.8 * shade);
		} else {
			vec3 herb = mix(vec3(0.2, 0.26, 0.1), vec3(0.35, 0.3, 0.12), fbm(p * 40.0));
			col = herb * (0.08 + SUN * lit * 0.8);
		}
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, win);
		vec3 earth = vec3(0.2, 0.16, 0.11) * (0.6 + 0.6 * fbm(p * 18.0));
		// Loose straw.
		float straw = smoothstep(0.72, 0.8, fbm(vec2(p.x * 90.0 + p.y * 30.0, p.y * 12.0)));
		earth = mix(earth, vec3(0.45, 0.37, 0.18), straw * 0.7);
		col = earth * (0.08 + SUN * lit * 0.9 * sh);
	} else {
		float sh = soft_shadow(p, sun_from);
		float ao = mix(0.45, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec3 wall = planks(p, 0.09, vec3(0.24, 0.15, 0.08));
		col = wall * (0.07 + SUN * (room * 0.7 + beam * 0.7 * sh)) * ao;
	}
	// The window itself, and the vats' dark liquid catching the light.
	float in_win = step(sd_box(p, win, vec2(0.08, 0.06), 0.005), 0.0);
	float mullion = step(0.006, abs(p.x - win.x)) * step(0.005, abs(p.y - win.y));
	col = mix(col, SUN * (0.9 + 0.2 * fbm(p * 10.0)) * mullion, in_win);
	for (int i = 0; i < 2; i++) {
		vec2 c = (i == 0) ? vec2(aspect() - 0.28, 0.705) : vec2(aspect() - 1.55, 0.745);
		float wdt = (i == 0) ? 0.11 : 0.08;
		float surf = smoothstep(0.004, -0.002, length((p - c) * vec2(1.0, wdt / 0.012)) - wdt);
		float ripple = 0.5 + 0.5 * sin(length(p - c) * 220.0 - TIME * 2.0);
		col = mix(col, vec3(0.14, 0.08, 0.03) * (0.6 + 0.6 * ripple * lit), surf);
	}
	col += SUN * beam * 0.07;
	col += motes(p, vec2(aspect() - 1.4, 0.15), vec2(aspect() - 0.1, 0.86), vec2(0.004, 0.008), 0.03, 0.25, 0.0022, SUN * 0.9) * (0.3 + beam);
	COLOR = finish(col, UV);
}
