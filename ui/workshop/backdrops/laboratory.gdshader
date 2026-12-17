shader_type canvas_item;
// Laboratory backdrop: an ashlar wall with an arched niche, shelves of flasks
// in coloured liquids, an alembic bubbling green over a blue burner.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 BREW = vec3(0.4, 1.0, 0.5);
const vec3 BURNER = vec3(0.35, 0.55, 1.0);
const float TABLE_Y = 0.72;
const float FLOOR_Y = 0.88;

vec2 flask_c() { return vec2(aspect() - 0.62, 0.58); }

float sd_niche(vec2 p) {
	vec2 c = vec2(aspect() - 0.55, 0.42);
	float arch = min(sd_box(p, c + vec2(0.0, 0.08), vec2(0.26, 0.22), 0.0), sd_circle(p, c - vec2(0.0, 0.14), 0.26));
	return arch;
}

float sd_table(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 0.65, TABLE_Y + 0.02), vec2(0.58, 0.02), 0.004);
	d = min(d, sd_box(p, vec2(r - 1.15, 0.8), vec2(0.022, 0.08), 0.002));
	d = min(d, sd_box(p, vec2(r - 0.15, 0.8), vec2(0.022, 0.08), 0.002));
	return d;
}

float sd_shelves(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 1.4, 0.36), vec2(0.2, 0.01), 0.002);
	d = min(d, sd_box(p, vec2(r - 1.4, 0.56), vec2(0.2, 0.01), 0.002));
	return d;
}

// Glassware: returns distance; id picks the liquid colour.
vec2 sd_glass(vec2 p) {
	float r = aspect();
	vec2 best = vec2(1e3, 0.0);
	for (int row = 0; row < 2; row++) {
		float y = (row == 0) ? 0.35 : 0.55;
		for (int i = 0; i < 4; i++) {
			float fi = float(i) + float(row) * 4.0;
			float x = r - 1.54 + float(i) * 0.09;
			float h = 0.035 + 0.03 * hash12(vec2(fi, 2.0));
			float kind = hash12(vec2(fi, 9.0));
			float d;
			if (kind < 0.5) {
				d = min(sd_circle(p, vec2(x, y - 0.03), 0.03), sd_box(p, vec2(x, y - 0.06 - h * 0.5), vec2(0.008, h * 0.5), 0.002));
			} else {
				d = sd_box(p, vec2(x, y - h), vec2(0.022, h), 0.006);
			}
			if (d < best.x) best = vec2(d, fi);
		}
	}
	// The alembic, its tripod-held flask, retort arm and receiver.
	vec2 fc = flask_c();
	float alembic = min(sd_circle(p, fc, 0.09), sd_box(p, fc - vec2(0.0, 0.12), vec2(0.018, 0.05), 0.004));
	alembic = min(alembic, sd_circle(p, fc - vec2(0.0, 0.18), 0.035));
	alembic = min(alembic, sd_seg(p, fc - vec2(-0.02, 0.19), fc + vec2(0.26, -0.06), 0.006));
	alembic = min(alembic, sd_circle(p, fc + vec2(0.3, 0.05), 0.045));
	if (alembic < best.x) best = vec2(alembic, 100.0);
	return best;
}

float sd_iron(vec2 p) {
	vec2 fc = flask_c();
	float d = sd_seg(p, fc + vec2(-0.08, 0.06), fc + vec2(-0.1, TABLE_Y - fc.y), 0.004);
	d = min(d, sd_seg(p, fc + vec2(0.08, 0.06), fc + vec2(0.1, TABLE_Y - fc.y), 0.004));
	d = min(d, sd_box(p, vec2(fc.x, TABLE_Y - 0.015), vec2(0.03, 0.015), 0.003));
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_table(p), sd_shelves(p)), min(sd_glass(p).x, sd_iron(p)));
}

// 1 wood, 2 glass, 3 iron.
vec2 scene(vec2 p) {
	vec2 res = vec2(min(sd_table(p), sd_shelves(p)), 1.0);
	float g = sd_glass(p).x;
	if (g < res.x) res = vec2(g, 2.0);
	float i = sd_iron(p);
	if (i < res.x) res = vec2(i, 3.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

vec3 liquid(float id) {
	float h = hash12(vec2(id, 5.0));
	if (h < 0.25) return vec3(0.75, 0.15, 0.2);
	if (h < 0.5) return vec3(0.2, 0.35, 0.9);
	if (h < 0.75) return vec3(0.9, 0.6, 0.15);
	return vec3(0.35, 0.85, 0.4);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 fc = flask_c();
	float pulse = 0.85 + 0.15 * sin(TIME * 1.4) + 0.05 * noise(vec2(TIME * 4.0, 1.0));
	float brew = pulse * 1.2 * falloff(p, fc, 2.0);
	vec2 burner_pos = vec2(fc.x, TABLE_Y - 0.035);
	float blue = flicker(2.0) * 0.5 * falloff(p, burner_pos, 6.0);
	// A candle on the left lights the shelves warmly.
	vec2 candle = vec2(aspect() - 1.12, 0.25);
	float warm = flicker(0.9) * 0.55 * falloff(p, candle, 2.4);
	vec3 light_col = BREW * brew + BURNER * blue + vec3(1.0, 0.72, 0.42) * warm + vec3(0.05);
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, fc);
		if (sc.y < 1.5) {
			col = timber(p, vec3(0.26, 0.16, 0.09)) * (0.06 + light_col * 0.8 * shade);
			col += BREW * rim(sc.x, n, p, fc, 0.008) * brew * 0.6;
		} else if (sc.y < 2.5) {
			vec2 g = sd_glass(p);
			vec3 liq = (g.y > 99.0) ? BREW : liquid(g.y);
			// Glass: liquid in the lower part, a thin bright wall, a highlight.
			float shelf_y = (g.y < 3.5) ? 0.35 : 0.55;
			float level = shelf_y - 0.03 - 0.03 * hash12(vec2(g.y, 7.0));
			float fill = (g.y > 99.0) ? step(fc.y - 0.03, p.y) * step(length(p - fc), 0.095) : step(level, p.y);
			vec3 glass = vec3(0.1, 0.13, 0.12) * (0.4 + length(light_col));
			vec3 inside = mix(glass, liq * ((g.y > 99.0) ? 1.4 * pulse : 0.3 + length(light_col) * 0.6), fill);
			float wall_line = smoothstep(-0.006, 0.0, sc.x);
			col = inside + vec3(0.5, 0.6, 0.6) * wall_line * (0.1 + length(light_col) * 0.4);
			col += vec3(0.8) * rim(sc.x, n, p, fc + vec2(-0.3, -0.3), 0.004) * 0.25;
		} else {
			col = vec3(0.12, 0.12, 0.13) * (0.06 + light_col * 0.7 * shade);
			col += (BREW * brew + BURNER * blue) * rim(sc.x, n, p, fc, 0.008) * 0.8;
		}
	} else if (p.y > FLOOR_Y) {
		vec4 fs = blocks(p * vec2(1.0, 3.0), vec2(0.22, 0.14), fc, vec3(0.14, 0.14, 0.15), vec3(0.03), 0.4, 14.0);
		col = fs.rgb * (0.06 + light_col * 0.7);
	} else {
		float sh = soft_shadow(p, fc);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec4 ash = blocks(p, vec2(0.16, 0.08), fc, vec3(0.27, 0.26, 0.26), vec3(0.04), 0.3, 16.0);
		vec3 wall = ash.rgb * (1.0 + ash.a * 0.6);
		// The niche is set back: darker, its rim catching the brew light.
		float niche = sd_niche(p);
		wall *= mix(0.45, 1.0, smoothstep(-0.01, 0.01, niche));
		wall += BREW * brew * 0.3 * smoothstep(0.015, 0.0, abs(niche));
		col = wall * (0.12 + light_col * 0.9 * sh) * ao;
	}
	// Burner flame, bubbles rising in the flask, a wisp of green vapour.
	vec2 bq = (p - burner_pos) * vec2(1.0, 1.0);
	float flame = smoothstep(0.012, 0.0, length(bq * vec2(1.6, 0.7) + vec2(0.0, 0.01)) - 0.008 * (0.8 + 0.4 * noise(vec2(TIME * 9.0, 0.0))));
	col += BURNER * flame * 1.8;
	// The candle on its holder.
	col = mix(col, vec3(0.75, 0.7, 0.6) * (0.3 + warm), smoothstep(0.002, -0.001, sd_box(p, candle + vec2(0.0, 0.03), vec2(0.008, 0.025), 0.003)));
	col += vec3(1.0, 0.8, 0.45) * 1.6 * smoothstep(0.009, 0.0, length((p - candle) * vec2(1.6, 0.8)));
	col += vec3(1.0, 0.7, 0.4) * 0.15 * smoothstep(0.08, 0.0, length(p - candle));
	if (length(p - fc) < 0.085) {
		col += BREW * motes(p, fc - vec2(0.08, 0.08), fc + vec2(0.08, 0.08), vec2(0.0, -0.05), 0.022, 0.35, 0.004, vec3(1.0));
	}
	float vapour = fbm(p * vec2(7.0, 3.0) + vec2(0.0, TIME * 0.15));
	float vmask = smoothstep(0.07, 0.0, abs(p.x - fc.x - (fc.y - 0.2 - p.y) * 0.3)) * smoothstep(fc.y - 0.2, fc.y - 0.5, p.y) * step(0.05, p.y);
	col += BREW * vapour * vmask * 0.18;
	COLOR = finish(col, UV);
}
