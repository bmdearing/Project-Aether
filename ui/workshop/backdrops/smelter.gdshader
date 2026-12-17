shader_type canvas_item;
// Smelter backdrop: a clay-daubed shaft furnace tapping molten metal into
// ingot moulds, timber posts against dark rubble, leather bellows.
#include "res://ui/workshop/backdrops/backdrop_common.gdshaderinc"

const vec3 MOLTEN = vec3(1.0, 0.5, 0.15);
const float FLOOR_Y = 0.86;

float fx() { return aspect() - 0.42; }
vec2 pour_light() { return vec2(fx() - 0.32, 0.74); }
vec2 top_light() { return vec2(fx(), 0.12); }

float sd_furnace(vec2 p) {
	return sd_trap(p - vec2(fx(), 0.5), 0.16, 0.25, 0.36);
}

float sd_iron(vec2 p) {
	float x = fx();
	float d = sd_seg(p, vec2(x - 0.2, 0.665), vec2(x - 0.3, 0.675), 0.012);
	d = min(d, sd_box(p, vec2(x - 0.36, 0.825), vec2(0.13, 0.035), 0.006));
	// Crucible tongs leaning on the post.
	float px = aspect() - 1.3;
	d = min(d, sd_seg(p, vec2(px + 0.03, 0.86), vec2(px + 0.09, 0.42), 0.006));
	d = min(d, sd_seg(p, vec2(px + 0.06, 0.86), vec2(px + 0.1, 0.42), 0.006));
	d = min(d, sd_ring(p, vec2(px + 0.11, 0.4), 0.03, 0.006));
	return d;
}

float sd_timber(vec2 p) {
	float r = aspect();
	float d = sd_box(p, vec2(r - 1.3, 0.45), vec2(0.03, 0.45), 0.004);
	d = min(d, sd_box(p, vec2(r - 1.05, 0.06), vec2(0.33, 0.028), 0.004));
	d = min(d, sd_seg(p, vec2(r - 1.27, 0.2), vec2(r - 1.12, 0.08), 0.016));
	return d;
}

float sd_bellows(vec2 p) {
	float x = fx() + 0.33;
	float d = sd_trap(vec2(p.y - 0.74, -(p.x - x)), 0.03, 0.07, 0.09);
	d = min(d, sd_seg(p, vec2(x - 0.09, 0.74), vec2(x - 0.17, 0.74), 0.008));
	return d;
}

float sd_occ(vec2 p) {
	return min(min(sd_iron(p), sd_timber(p)), sd_bellows(p));
}

// 1 clay furnace, 2 iron, 3 timber, 4 leather.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_furnace(p), 1.0);
	float a = sd_iron(p);
	if (a < res.x) res = vec2(a, 2.0);
	float t = sd_timber(p);
	if (t < res.x) res = vec2(t, 3.0);
	float b = sd_bellows(p);
	if (b < res.x) res = vec2(b, 4.0);
	return res;
}

#include "res://ui/workshop/backdrops/backdrop_lighting.gdshaderinc"

float sd_stream(vec2 p) {
	float x = fx();
	float wob = (noise(vec2(p.y * 40.0 - TIME * 6.0, 0.0)) - 0.5) * 0.004;
	return sd_seg(p + vec2(wob, 0.0), vec2(x - 0.3, 0.676), vec2(x - 0.315, 0.8), 0.008);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect(), UV.y);
	vec2 l1 = pour_light();
	vec2 l2 = top_light();
	float fl = flicker(1.3);
	float lit = fl * (1.1 * falloff(p, l1, 2.2) + 0.6 * falloff(p, l2, 3.0));
	vec2 sc = scene(p);
	vec3 col;
	if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		float shade = edge_shade(sc.x, n, p, l1);
		if (sc.y < 1.5) {
			// Clay daub over stone, scorched dark near the top, iron hoops.
			vec3 clay = plaster(p * 1.3, vec3(0.42, 0.25, 0.15));
			clay *= mix(0.35, 1.0, smoothstep(0.14, 0.45, p.y));
			float hoop = 0.0;
			for (int i = 0; i < 3; i++) {
				hoop = max(hoop, smoothstep(0.014, 0.008, abs(p.y - (0.3 + float(i) * 0.2))));
			}
			clay = mix(clay, vec3(0.08, 0.075, 0.07), hoop);
			col = clay * (0.06 + lit * 0.6 * shade);
			// Heat glow round the tap hole and up the cracks.
			float tap = falloff(p, vec2(fx() - 0.2, 0.665), 18.0);
			col += MOLTEN * tap * 1.4 * fl;
			// Lit from the tap side, darker round the back.
			col *= mix(0.6, 1.2, smoothstep(fx() + 0.2, fx() - 0.2, p.x));
		} else if (sc.y < 2.5) {
			col = vec3(0.12, 0.11, 0.11) * (0.7 + 0.5 * fbm(p * 40.0)) * (0.06 + lit * 0.5 * shade);
			col += MOLTEN * rim(sc.x, n, p, l1, 0.016) * lit * 1.2;
		} else if (sc.y < 3.5) {
			vec3 beam = (abs(n.x) > abs(n.y) || p.y < 0.1) ? timber(p, vec3(0.22, 0.13, 0.07)) : timber(p.yx, vec3(0.22, 0.13, 0.07));
			col = beam * (0.06 + lit * 0.5 * shade);
			col += MOLTEN * rim(sc.x, n, p, l1, 0.012) * lit * 0.5;
		} else {
			float folds = 0.6 + 0.4 * sin((p.y - 0.74) * 160.0);
			col = vec3(0.24, 0.13, 0.07) * folds * (0.7 + 0.5 * fbm(p * 30.0)) * (0.06 + lit * 0.55 * shade);
		}
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, l1);
		vec3 earth = vec3(0.2, 0.15, 0.11) * (0.6 + 0.6 * fbm(p * 18.0));
		float slag = step(0.8, noise(p * 160.0)) * 0.4;
		col = (earth + slag * vec3(0.05)) * (0.09 + lit * 0.9 * sh);
	} else {
		float sh = soft_shadow(p, l1);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec4 rubble = blocks(p, vec2(0.1, 0.07), l1, vec3(0.13, 0.12, 0.12), vec3(0.02), 0.7, 18.0);
		col = rubble.rgb * (0.06 + lit * 0.85 * sh * (1.0 + rubble.a * 0.8)) * ao;
	}

	// Molten stream, the tap, the hot ingots in the mould and the furnace top.
	float st = sd_stream(p);
	float flow = 0.7 + 0.5 * noise(vec2(p.x * 200.0, p.y * 60.0 - TIME * 8.0));
	col = mix(col, MOLTEN * 2.2 * flow, smoothstep(0.002, -0.001, st));
	col += MOLTEN * 0.25 * smoothstep(0.03, 0.0, st);
	col = mix(col, vec3(1.0, 0.75, 0.35) * 2.0 * fl, smoothstep(0.003, -0.002, sd_circle(p, vec2(fx() - 0.2, 0.665), 0.02)));
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float cav = sd_box(p, vec2(fx() - 0.44 + fi * 0.08, 0.812), vec2(0.03, 0.012), 0.004);
		vec3 heat = mix(vec3(0.5, 0.06, 0.0), MOLTEN * 1.8, 1.0 - fi * 0.45);
		col = mix(col, heat * (0.8 + 0.3 * noise(p * 80.0 + TIME)), smoothstep(0.002, -0.002, cav));
	}
	// Flames licking out of the furnace top.
	float tongues = fbm(vec2(p.x * 14.0, p.y * 8.0 + TIME * 1.8));
	float over = 0.14 - p.y;
	float flame = smoothstep(0.15, 0.1, abs(p.x - fx())) * step(0.0, over) * smoothstep(0.55, 0.75, tongues + 0.35 - over * 4.0);
	col = mix(col, mix(MOLTEN, vec3(1.0, 0.85, 0.5), smoothstep(0.06, 0.0, over)) * 1.6 * fl, flame);
	col += MOLTEN * 0.4 * smoothstep(0.1, 0.0, abs(over)) * smoothstep(0.2, 0.1, abs(p.x - fx()));
	// Haze and sparks over the pour and the top.
	float smoke = fbm(p * vec2(3.0, 2.0) + vec2(0.0, TIME * 0.05));
	col += MOLTEN * smoke * lit * 0.1 * smoothstep(0.7, 0.0, p.y);
	col += motes(p, vec2(fx() - 0.5, 0.45), vec2(fx() - 0.1, 0.86), vec2(0.0, -0.11), 0.04, 0.2, 0.0028, MOLTEN * 1.6);
	col += motes(p, vec2(fx() - 0.2, 0.0), vec2(fx() + 0.2, 0.2), vec2(0.0, -0.08), 0.05, 0.25, 0.003, MOLTEN * 1.4);
	COLOR = finish(col, UV);
}
