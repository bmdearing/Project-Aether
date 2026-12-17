shader_type canvas_item;
// Salvage Station backdrop: weathered planks, a heap of broken armour and
// blades, hanging chains, and a grinding wheel throwing bursts of sparks.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 DAY = vec3(0.6, 0.68, 0.8);
const vec3 SPARK = vec3(1.0, 0.62, 0.22);
const float FLOOR_Y = 0.86;

vec2 wheel_c() { return vec2(aspect() - 0.4, 0.6); }
vec2 window_pos() { return vec2(aspect() - 1.35, 0.15); }

float sd_heap(vec2 p) {
	float r = aspect();
	float base = FLOOR_Y;
	// A lumpy mound with plates and a broken blade sticking out.
	float mound = sd_trap(p - vec2(r - 1.0, base - 0.08), 0.12, 0.32, 0.08) + (fbm3(p * 25.0) - 0.5) * 0.04;
	float d = mound;
	d = min(d, sd_trap(vec2(p.x - (r - 1.13), p.y - (base - 0.17)) * mat2(vec2(0.9, -0.42), vec2(0.42, 0.9)), 0.04, 0.07, 0.04));
	d = min(d, sd_seg(p, vec2(r - 0.92, base - 0.12), vec2(r - 0.8, base - 0.36), 0.01));
	d = min(d, sd_circle(p, vec2(r - 1.02, base - 0.17), 0.05));
	d = min(d, sd_box(p, vec2(r - 0.86, base - 0.14), vec2(0.05, 0.02), 0.006));
	return d;
}

float sd_grinder(vec2 p) {
	vec2 c = wheel_c();
	float d = sd_seg(p, c, vec2(c.x - 0.04, FLOOR_Y), 0.012);
	d = min(d, sd_seg(p, c, vec2(c.x + 0.05, FLOOR_Y), 0.012));
	d = min(d, sd_seg(p, c + vec2(0.06, 0.2), vec2(c.x + 0.12, FLOOR_Y - 0.01), 0.008));
	return d;
}

float sd_chains(vec2 p) {
	float r = aspect();
	float d = 1e3;
	for (int i = 0; i < 2; i++) {
		float x = r - 1.55 + float(i) * 0.12;
		float len = 0.35 + float(i) * 0.1;
		float sway = sin(TIME * 0.6 + float(i)) * 0.006;
		vec2 q = p - vec2(x + sway * (p.y / len), 0.0);
		float link = fract(q.y / 0.03);
		float ring = abs(length(vec2(q.x * ((int(floor(q.y / 0.03)) % 2 == 0) ? 1.0 : 2.5), (link - 0.5) * 0.03)) - 0.009) - 0.003;
		d = min(d, max(ring, p.y - len));
	}
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_heap(p), sd_grinder(p)), sd_chains(p));
}

// 1 scrap iron, 2 grinder frame, 3 chain, 4 grindstone.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_heap(p), 1.0);
	float g = sd_grinder(p);
	if (g < res.x) res = vec2(g, 2.0);
	float c = sd_chains(p);
	if (c < res.x) res = vec2(c, 3.0);
	float w = sd_circle(p, wheel_c(), 0.13);
	if (w < res.x) res = vec2(w, 4.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

// Sparks thrown off the wheel's left edge in arcs, in bursts.
vec3 sparks(vec2 p) {
	vec2 src = wheel_c() + vec2(-0.12, -0.04);
	float burst = smoothstep(0.3, 0.6, noise(vec2(TIME * 0.8, 3.0)));
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 26; i++) {
		float fi = float(i);
		float life = 0.7 + 0.5 * hash12(vec2(fi, 1.0));
		float t = fract(TIME / life + hash12(vec2(fi, 2.0)));
		float speed = 0.5 + 0.4 * hash12(vec2(fi, 3.0));
		float ang = 3.3 + hash12(vec2(fi, 4.0)) * 0.9;
		vec2 v = vec2(cos(ang), sin(ang)) * speed;
		vec2 pos = src + v * t * life + vec2(0.0, 0.9) * t * t * life * life;
		vec2 tail = src + v * max(t - 0.04, 0.0) * life + vec2(0.0, 0.9) * pow(max(t - 0.04, 0.0) * life, 2.0);
		float d = sd_seg(p, tail, pos, 0.0);
		acc += SPARK * smoothstep(0.0025, 0.0, d) * (1.0 - t) * 1.6;
	}
	return acc * burst;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 win = window_pos();
	vec2 sun_dir = normalize(vec2(0.6, 1.0));
	float beam = shaft(p, win, sun_dir, 0.1, 1.2);
	float burst = smoothstep(0.3, 0.6, noise(vec2(TIME * 0.8, 3.0)));
	vec2 src = wheel_c() + vec2(-0.12, -0.04);
	float spark_light = burst * (0.7 + 0.3 * noise(vec2(TIME * 20.0, 0.0))) * 0.6 * falloff(p, src, 4.0);
	float day = 0.6 * falloff(p, win + vec2(0.2, 0.4), 1.3) + 0.1;
	vec3 light_col = DAY * (day + beam * 0.4) + SPARK * spark_light;
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, win);
		if (sc.y < 1.5) {
			// Rusty scrap: dented plates, orange rust blooms.
			float rust = smoothstep(0.45, 0.7, fbm(p * 14.0));
			vec3 metal = mix(vec3(0.2, 0.2, 0.21), vec3(0.32, 0.14, 0.06), rust) * (0.6 + 0.6 * fbm(p * 50.0));
			float dent = smoothstep(0.02, 0.0, abs(fbm3(p * 30.0) - 0.5)) * 0.3;
			col = metal * (1.0 + dent) * (0.07 + light_col * 0.9 * shade);
			col += (DAY * 0.4 + SPARK * spark_light * 2.0) * rim(sc.x, n, p, src, 0.01) * 0.8;
		} else if (sc.y < 2.5) {
			col = timber(p.yx, vec3(0.24, 0.17, 0.11)) * (0.06 + light_col * 0.8 * shade);
		} else if (sc.y < 3.5) {
			col = vec3(0.18, 0.17, 0.17) * (0.1 + light_col * 0.9);
		} else {
			// The grindstone spins: grit streaks turn about the centre.
			vec2 q = p - wheel_c();
			float a = atan(q.y, q.x) - TIME * 4.0;
			float grit = 0.75 + 0.25 * sin(a * 7.0 + length(q) * 80.0) * fbm3(q * 40.0);
			vec3 stone = vec3(0.34, 0.31, 0.27) * grit;
			stone = mix(stone, vec3(0.12), smoothstep(0.025, 0.02, length(q)));
			col = stone * (0.08 + light_col * 0.8 * shade);
			col += SPARK * spark_light * 1.5 * smoothstep(0.02, 0.0, length(p - src));
		}
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, win);
		vec3 grime = vec3(0.13, 0.12, 0.11) * (0.6 + 0.6 * fbm(p * 18.0));
		float filings = step(0.82, noise(p * 220.0)) * 0.3;
		col = (grime + filings * vec3(0.08)) * (0.06 + light_col * 0.9 * sh);
	} else {
		float sh = soft_shadow(p, win);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		// Grey weathered planks streaked with rust from the nails.
		vec3 wall = planks(p, 0.1, vec3(0.22, 0.2, 0.18));
		float streak = smoothstep(0.6, 0.8, fbm(vec2(p.x * 40.0, p.y * 3.0))) * 0.5;
		wall = mix(wall, vec3(0.25, 0.12, 0.05), streak);
		col = wall * (0.06 + DAY * (day + beam * 0.6 * sh) + SPARK * spark_light) * ao;
	}
	float in_win = step(sd_box(p, win, vec2(0.08, 0.055), 0.004), 0.0);
	float muntin = step(0.005, abs(p.x - win.x));
	col = mix(col, DAY * (0.55 + 0.2 * fbm(p * 8.0)) * muntin, in_win);
	col += DAY * beam * 0.06;
	col += sparks(p);
	col += motes(p, vec2(aspect() - 1.6, 0.15), vec2(aspect() - 0.6, 0.86), vec2(0.003, 0.008), 0.04, 0.18, 0.002, DAY * 0.6) * (0.3 + beam);
	COLOR = finish(col, UV);
}
