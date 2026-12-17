shader_type canvas_item;
// Refinery backdrop: a copper pot still on a brick firebox, swan neck into a
// worm tub, a drip into a glass jar; oil jars on a shelf, a cold lantern,
// whitewashed plaster.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 BURN = vec3(1.0, 0.5, 0.2);
const vec3 LAMP = vec3(0.55, 0.85, 0.9);
const vec3 COPPER = vec3(0.55, 0.27, 0.13);
const float FLOOR_Y = 0.86;

float px() { return aspect() - 0.78; }
vec2 fire_light() { return vec2(px(), 0.83); }
vec2 lamp_light() { return vec2(aspect() - 1.2, 0.24); }

float sd_copper(vec2 p) {
	float x = px();
	float d = sd_circle(p, vec2(x, 0.66), 0.15);
	d = smin(d, sd_trap(p - vec2(x, 0.5), 0.04, 0.09, 0.05), 0.02);
	d = smin(d, sd_circle(p, vec2(x, 0.43), 0.065), 0.015);
	// Swan neck down to the worm tub, and the outlet spout.
	d = min(d, sd_seg(p, vec2(x + 0.04, 0.39), vec2(x + 0.22, 0.34), 0.012));
	d = min(d, sd_seg(p, vec2(x + 0.22, 0.34), vec2(x + 0.43, 0.52), 0.01));
	d = min(d, sd_seg(p, vec2(x + 0.58, 0.74), vec2(x + 0.66, 0.77), 0.007));
	return d;
}

float sd_brick(vec2 p) {
	return sd_box(p, vec2(px(), 0.83), vec2(0.17, 0.035), 0.004);
}

float sd_wood(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(px() + 0.48, 0.7), vec2(0.1, 0.16), 0.02);
	d = min(d, sd_box(p, vec2(r - 1.33, 0.44), vec2(0.22, 0.012), 0.003));
	d = min(d, sd_seg(p, vec2(r - 1.5, 0.45), vec2(r - 1.5, 0.52), 0.006));
	d = min(d, sd_seg(p, vec2(r - 1.16, 0.45), vec2(r - 1.16, 0.52), 0.006));
	return d;
}

float sd_jars(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 1.48, 0.385), vec2(0.035, 0.045), 0.012);
	d = min(d, sd_box(p, vec2(r - 1.38, 0.395), vec2(0.03, 0.035), 0.01));
	d = min(d, sd_box(p, vec2(r - 1.29, 0.375), vec2(0.04, 0.055), 0.014));
	d = min(d, sd_box(p, vec2(r - 1.19, 0.4), vec2(0.025, 0.03), 0.008));
	d = min(d, sd_box(p, vec2(px() + 0.68, 0.825), vec2(0.035, 0.035), 0.01));
	return d;
}

float sd_lantern(vec2 p) {
	vec2 c = lamp_light();
	float d = sd_box(p, c, vec2(0.025, 0.035), 0.006);
	d = min(d, sd_seg(p, c - vec2(0.0, 0.035), c - vec2(0.0, 0.2), 0.003));
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_copper(p), sd_wood(p)), sd_jars(p));
}

// 1 copper, 2 brick, 3 wood, 4 glass, 5 lantern.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_copper(p), 1.0);
	float b = sd_brick(p);
	if (b < res.x) res = vec2(b, 2.0);
	float w = sd_wood(p);
	if (w < res.x) res = vec2(w, 3.0);
	float j = sd_jars(p);
	if (j < res.x) res = vec2(j, 4.0);
	float l = sd_lantern(p);
	if (l < res.x) res = vec2(l, 5.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 lf = fire_light();
	vec2 ll = lamp_light();
	float fl = flicker(1.6);
	float fire = fl * 0.8 * falloff(p, lf, 3.2);
	float lamp = (0.95 + 0.05 * sin(TIME * 1.3)) * 0.9 * falloff(p, ll, 2.6);
	vec3 light_col = BURN * fire + LAMP * lamp;
	float lit = fire + lamp;
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, ll);
		if (sc.y < 1.5) {
			// Hammered copper: dimpled, polished bands, bright rims.
			float dimple = fbm(p * 70.0);
			vec3 cu = COPPER * (0.7 + 0.5 * dimple);
			float band = 0.5 + 0.5 * sin((p.x - px()) * 40.0);
			col = cu * (0.08 + light_col * 0.8 * shade) + cu * band * lamp * 0.25;
			col += (BURN * fire * 1.4 + LAMP * lamp * 1.1) * rim(sc.x, n, p, ll, 0.02) * vec3(1.0, 0.75, 0.55);
			col += BURN * fire * 1.6 * rim(sc.x, n, p, lf, 0.02);
		} else if (sc.y < 2.5) {
			vec4 br = blocks(p, vec2(0.05, 0.024), lf, vec3(0.34, 0.14, 0.08), vec3(0.15, 0.14, 0.12), 0.0, 60.0);
			col = br.rgb * (0.08 + light_col * 0.7 * (1.0 + br.a * 0.6));
			// The firebox mouth.
			float mouth = sd_box(p, vec2(px(), 0.835), vec2(0.06, 0.018), 0.012);
			float coals = 0.6 + 0.6 * fbm(p * 60.0 + TIME * 0.5);
			col = mix(col, BURN * coals * 1.8 * fl, smoothstep(0.002, -0.002, mouth));
		} else if (sc.y < 3.5) {
			vec3 wood = timber(p, vec3(0.26, 0.16, 0.08));
			// Hoops on the worm tub.
			float hoop = step(abs(p.x - px() - 0.48), 0.1) * (step(abs(p.y - 0.6), 0.007) + step(abs(p.y - 0.8), 0.007));
			wood = mix(wood, vec3(0.1), clamp(hoop, 0.0, 1.0));
			col = wood * (0.08 + light_col * 0.7 * shade);
		} else if (sc.y < 4.5) {
			// Glass jars of oil: amber fill, a cold highlight down one side.
			float level = step(0.35, fract(p.y * 3.0 + 0.2)) * 0.0 + smoothstep(0.01, 0.0, sc.x + 0.004);
			vec3 oil = vec3(0.45, 0.28, 0.06) * (0.6 + 0.4 * fbm(p * 40.0));
			col = oil * (0.15 + light_col * 0.9) + LAMP * rim(sc.x, n, p, ll, 0.008) * lamp * 1.4;
			col = mix(col, col * 1.5, level * 0.3);
		} else {
			col = vec3(0.08) + LAMP * 1.6 * smoothstep(0.004, -0.01, sd_box(p, ll, vec2(0.017, 0.025), 0.004));
		}
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, ll);
		vec4 fl_st = blocks(p * vec2(1.0, 3.0), vec2(0.2, 0.15), ll, vec3(0.17, 0.16, 0.15), vec3(0.04), 0.4, 14.0);
		col = fl_st.rgb * (0.08 + light_col * 0.8 * sh);
	} else {
		float sh = soft_shadow(p, ll);
		float ao = mix(0.45, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec3 wall = plaster(p, vec3(0.34, 0.33, 0.3));
		// Smoke stain climbing the wall above the firebox.
		wall *= mix(0.45, 1.0, smoothstep(0.0, 0.25, abs(p.x - px()) + p.y * 0.25 - 0.1));
		col = wall * (0.06 + light_col * 0.85 * sh) * ao;
	}

	// The drip from the spout into the jar, steam off the helmet.
	float drip_t = fract(TIME * 0.7);
	vec2 drop = vec2(px() + 0.665, 0.78 + drip_t * 0.03);
	col += vec3(0.6, 0.4, 0.15) * smoothstep(0.005, 0.0, length(p - drop)) * (1.0 - drip_t);
	float steam = fbm(p * vec2(6.0, 3.0) + vec2(0.0, TIME * 0.12));
	float steam_mask = smoothstep(0.12, 0.0, abs(p.x - px() - (0.38 - p.y) * 0.2)) * smoothstep(0.38, 0.1, p.y) * smoothstep(0.0, 0.1, p.y);
	col += vec3(0.6, 0.65, 0.68) * steam * steam_mask * 0.12;
	col += LAMP * 0.25 * smoothstep(0.06, 0.0, length(p - ll));
	col += motes(p, vec2(aspect() - 1.6, 0.1), vec2(aspect() - 0.8, 0.6), vec2(0.004, -0.006), 0.05, 0.15, 0.0022, LAMP * 0.6);
	COLOR = finish(col, UV);
}
