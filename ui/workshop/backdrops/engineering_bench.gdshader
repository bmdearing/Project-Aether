shader_type canvas_item;
// Engineering Bench backdrop: a brick workshop wall with a pegboard of tools,
// a pinned blueprint, brass gears turning, a swinging pendulum, a workbench
// with a vise, under a warm oil lamp.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 LAMP = vec3(1.0, 0.78, 0.48);
const vec3 BRASS = vec3(0.62, 0.45, 0.18);
const float BENCH_Y = 0.7;
const float FLOOR_Y = 0.88;

vec2 lamp_pos() { return vec2(aspect() - 0.78, 0.33); }

float sd_cog(vec2 p, vec2 c, float r, float teeth, float angle) {
	vec2 q = p - c;
	float a = atan(q.y, q.x) + angle;
	float tooth = smoothstep(0.2, 0.5, abs(fract(a * teeth / TAU) - 0.5) * 2.0);
	float d = length(q) - (r * 0.84 + r * 0.16 * tooth);
	d = max(d, -(length(q) - r * 0.22));
	return d;
}

float sd_gears(vec2 p) {
	float r = aspect();
	float d = sd_cog(p, vec2(r - 0.3, 0.3), 0.13, 12.0, TIME * 0.3);
	d = min(d, sd_cog(p, vec2(r - 0.14, 0.5), 0.08, 8.0, -TIME * 0.3 * 12.0 / 8.0 + 0.2));
	d = min(d, sd_cog(p, vec2(r - 0.47, 0.5), 0.07, 7.0, -TIME * 0.3 * 12.0 / 7.0));
	return d;
}

float sd_board(vec2 p) {
	return sd_box(p, vec2(aspect() - 1.25, 0.37), vec2(0.27, 0.2), 0.004);
}

float sd_tools(vec2 p) {
	float r = aspect();
	float x = r - 1.25;
	// Wrench, saw, calipers, hammer, screwdriver.
	float d = sd_seg(p, vec2(x - 0.2, 0.24), vec2(x - 0.2, 0.45), 0.008);
	d = min(d, sd_ring(p, vec2(x - 0.2, 0.235), 0.02, 0.007));
	d = min(d, sd_trap(p - vec2(x - 0.08, 0.36), 0.025, 0.045, 0.1));
	d = min(d, sd_box(p, vec2(x - 0.08, 0.245), vec2(0.03, 0.018), 0.008));
	d = min(d, sd_seg(p, vec2(x + 0.04, 0.24), vec2(x + 0.0, 0.46), 0.004));
	d = min(d, sd_seg(p, vec2(x + 0.04, 0.24), vec2(x + 0.08, 0.46), 0.004));
	d = min(d, sd_seg(p, vec2(x + 0.16, 0.24), vec2(x + 0.16, 0.44), 0.006));
	d = min(d, sd_box(p, vec2(x + 0.16, 0.24), vec2(0.035, 0.013), 0.003));
	d = min(d, sd_seg(p, vec2(x + 0.23, 0.25), vec2(x + 0.23, 0.43), 0.004));
	return d;
}

float sd_bench(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 0.8, BENCH_Y + 0.02), vec2(0.72, 0.022), 0.004);
	d = min(d, sd_box(p, vec2(r - 1.45, 0.8), vec2(0.025, 0.08), 0.002));
	d = min(d, sd_box(p, vec2(r - 0.15, 0.8), vec2(0.025, 0.08), 0.002));
	return d;
}

float sd_vise(vec2 p) {
	float x = aspect() - 0.62;
	float d = sd_box(p, vec2(x, BENCH_Y - 0.03), vec2(0.06, 0.03), 0.006);
	d = min(d, sd_box(p, vec2(x - 0.03, BENCH_Y - 0.075), vec2(0.018, 0.02), 0.003));
	d = min(d, sd_box(p, vec2(x + 0.03, BENCH_Y - 0.075), vec2(0.018, 0.02), 0.003));
	d = min(d, sd_seg(p, vec2(x + 0.06, BENCH_Y - 0.03), vec2(x + 0.13, BENCH_Y - 0.03), 0.005));
	return d;
}

float sd_pendulum(vec2 p) {
	vec2 pivot = vec2(aspect() - 0.6, 0.08);
	float a = sin(TIME * 1.6) * 0.22;
	vec2 bob = pivot + vec2(sin(a), cos(a)) * 0.3;
	return min(sd_seg(p, pivot, bob, 0.003), sd_circle(p, bob, 0.03));
}

float sd_occ(vec2 p) {
	return min(min(sd_gears(p), sd_tools(p)), min(sd_bench(p), min(sd_vise(p), sd_pendulum(p))));
}

// 1 brass, 2 pegboard, 3 tools, 4 bench, 5 iron.
vec2 scene(vec2 p) {
	vec2 res = vec2(min(sd_gears(p), sd_pendulum(p)), 1.0);
	float t = sd_tools(p);
	if (t < res.x) res = vec2(t, 3.0);
	float b = sd_bench(p);
	if (b < res.x) res = vec2(b, 4.0);
	float v = sd_vise(p);
	if (v < res.x) res = vec2(v, 5.0);
	float pb = sd_board(p);
	if (res.x > 0.0 && pb < 0.0) res = vec2(pb, 2.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 lp = lamp_pos();
	float fl = flicker(0.7);
	float lit = fl * 1.0 * falloff(p, lp, 1.9) + 0.05;
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, lp);
		if (sc.y < 1.5) {
			vec3 b = BRASS * (0.7 + 0.5 * fbm(p * 50.0));
			col = b * (0.07 + LAMP * lit * 0.9 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.012) * lit * 1.3;
		} else if (sc.y < 2.5) {
			// Pegboard: pale board, a grid of dark holes.
			vec2 g = fract(p / 0.03) - 0.5;
			float hole = smoothstep(0.2, 0.14, length(g));
			col = vec3(0.32, 0.24, 0.15) * (0.75 + 0.3 * fbm(p * 30.0)) * (1.0 - hole * 0.7) * (0.07 + LAMP * lit * 0.8);
		} else if (sc.y < 3.5) {
			col = vec3(0.16, 0.16, 0.17) * (0.07 + LAMP * lit * 0.7 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.008) * lit * 1.0;
		} else if (sc.y < 4.5) {
			col = timber(p, vec3(0.3, 0.19, 0.1)) * (0.07 + LAMP * lit * 0.8 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.008) * lit * 0.5;
		} else {
			col = vec3(0.14, 0.16, 0.15) * (0.07 + LAMP * lit * 0.7 * shade);
			col += LAMP * rim(sc.x, n, p, lp, 0.01) * lit * 1.0;
		}
	} else if (p.y > FLOOR_Y) {
		col = vec3(0.13, 0.12, 0.11) * (0.6 + 0.6 * fbm(p * 14.0)) * (0.06 + LAMP * lit * 0.8);
	} else {
		float sh = soft_shadow(p, lp);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec4 br = blocks(p, vec2(0.075, 0.034), lp, vec3(0.3, 0.14, 0.09), vec3(0.08, 0.07, 0.06), 0.0, 40.0);
		col = br.rgb * (0.06 + LAMP * lit * 0.85 * sh * (1.0 + br.a * 0.7)) * ao;
	}
	// The blueprint pinned up beside the board.
	vec2 bp = vec2(aspect() - 0.72, 0.2);
	float sheet = sd_box(p, bp, vec2(0.09, 0.065), 0.0);
	if (sheet < 0.0 && sc.x > 0.0) {
		vec2 q = (p - bp) / vec2(0.09, 0.065);
		float grid = smoothstep(0.04, 0.0, abs(fract(q.x * 6.0) - 0.5) - 0.46) + smoothstep(0.04, 0.0, abs(fract(q.y * 5.0) - 0.5) - 0.46);
		float drawing = smoothstep(0.03, 0.0, abs(length(q - vec2(-0.2, 0.0)) - 0.45)) + smoothstep(0.03, 0.0, abs(q.y + 0.1 * sin(q.x * 6.0)) ) * step(0.1, q.x);
		vec3 paper = vec3(0.12, 0.2, 0.36) + vec3(0.5, 0.6, 0.7) * clamp(grid * 0.15 + drawing * 0.6, 0.0, 1.0);
		col = paper * (0.15 + LAMP * lit * 0.8);
	}
	col += LAMP * 0.5 * fl * smoothstep(0.03, 0.0, length(p - lp));
	col += LAMP * 0.12 * fl * smoothstep(0.15, 0.0, length(p - lp));
	col += motes(p, vec2(aspect() - 1.5, 0.1), vec2(aspect() - 0.1, 0.86), vec2(0.002, 0.006), 0.05, 0.15, 0.0022, LAMP * 0.4) * (0.3 + lit);
	COLOR = finish(col, UV);
}
