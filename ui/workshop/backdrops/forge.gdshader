shader_type canvas_item;
// Forge station backdrop: a smithy wall lit by the hearth. Side-on 2D scene
// built from signed distance shapes, lit by one flickering point light with
// soft shadows, rim light on metal, smoke, embers and a cold window shaft.
// Units: y 0 (top) to 1 (bottom), x 0 to aspect.

uniform vec2 rect_size = vec2(1440.0, 860.0);
uniform float exposure = 1.5;
// How much of the scene shows over the panel; low keeps the menu readable.
uniform float opacity : hint_range(0.0, 1.0) = 0.45;

const vec3 FIRE = vec3(1.0, 0.52, 0.2);
const vec3 MOON = vec3(0.42, 0.55, 0.78);
const float FLOOR_Y = 0.86;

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

float aspect() {
	return rect_size.x / rect_size.y;
}

vec2 fire_pos() {
	return vec2(aspect() - 0.37, 0.67);
}

float sd_opening(vec2 p) {
	return sd_box(p, vec2(aspect() - 0.37, 0.67), vec2(0.17, 0.09), 0.05);
}

float sd_hearth(vec2 p) {
	float x = aspect() - 0.37;
	float d = sd_box(p, vec2(x, 0.69), vec2(0.27, 0.17), 0.01);
	d = min(d, sd_trap(p - vec2(x, 0.38), 0.12, 0.3, 0.14));
	d = min(d, sd_box(p, vec2(x, 0.1), vec2(0.1, 0.15), 0.0));
	d = min(d, sd_box(p, vec2(x, 0.525), vec2(0.31, 0.018), 0.004));
	return max(d, -sd_opening(p));
}

float sd_anvil(vec2 p) {
	float cx = aspect() - 0.95;
	float d = sd_box(p, vec2(cx, 0.645), vec2(0.15, 0.025), 0.004);
	vec2 h = p - vec2(cx - 0.225, 0.652);
	d = smin(d, sd_trap(vec2(h.y, h.x), 0.004, 0.026, 0.075), 0.01);
	d = min(d, sd_box(p, vec2(cx + 0.17, 0.638), vec2(0.03, 0.014), 0.003));
	d = smin(d, sd_trap(p - vec2(cx, 0.697), 0.1, 0.055, 0.03), 0.012);
	d = smin(d, sd_trap(p - vec2(cx, 0.74), 0.06, 0.12, 0.016), 0.01);
	// The hammer resting on the face.
	d = min(d, sd_seg(p, vec2(cx - 0.02, 0.614), vec2(cx + 0.17, 0.609), 0.006));
	d = min(d, sd_box(p, vec2(cx - 0.04, 0.604), vec2(0.018, 0.017), 0.003));
	return d;
}

float sd_wood(vec2 p) {
	float cx = aspect() - 0.95;
	float d = sd_box(p, vec2(cx, 0.81), vec2(0.11, 0.052), 0.012);
	d = min(d, sd_box(p, vec2(cx - 0.42, 0.79), vec2(0.08, 0.072), 0.022));
	return d;
}

float sd_tools(vec2 p) {
	float r = aspect();
	float d = sd_seg(p, vec2(r - 1.36, 0.22), vec2(r - 0.76, 0.22), 0.006);
	float x0 = r - 1.25;
	d = min(d, sd_seg(p, vec2(x0, 0.22), vec2(x0 - 0.03, 0.42), 0.0055));
	d = min(d, sd_seg(p, vec2(x0, 0.22), vec2(x0 + 0.03, 0.42), 0.0055));
	d = min(d, sd_seg(p, vec2(x0 - 0.03, 0.42), vec2(x0 - 0.006, 0.47), 0.006));
	d = min(d, sd_seg(p, vec2(x0 + 0.03, 0.42), vec2(x0 + 0.006, 0.47), 0.006));
	float x1 = r - 1.09;
	d = min(d, sd_seg(p, vec2(x1, 0.22), vec2(x1, 0.39), 0.0065));
	d = min(d, sd_box(p, vec2(x1, 0.405), vec2(0.042, 0.018), 0.004));
	float x2 = r - 0.96;
	d = min(d, sd_seg(p, vec2(x2, 0.22), vec2(x2, 0.47), 0.005));
	d = min(d, sd_seg(p, vec2(x2, 0.47), vec2(x2 + 0.025, 0.455), 0.005));
	float x3 = r - 0.85;
	d = min(d, sd_seg(p, vec2(x3, 0.22), vec2(x3, 0.35), 0.0055));
	d = min(d, sd_box(p, vec2(x3, 0.362), vec2(0.03, 0.014), 0.003));
	return d;
}

// Things that cast shadows (the hearth holds the light, so it doesn't).
float sd_occluders(vec2 p) {
	return min(min(sd_anvil(p), sd_wood(p)), sd_tools(p));
}

// 1 hearth stone, 2 iron, 3 wood.
vec2 scene(vec2 p) {
	vec2 res = vec2(sd_hearth(p), 1.0);
	float a = min(sd_anvil(p), sd_tools(p));
	if (a < res.x) res = vec2(a, 2.0);
	float w = sd_wood(p);
	if (w < res.x) res = vec2(w, 3.0);
	return res;
}

vec2 normal_at(vec2 p) {
	vec2 e = vec2(0.0015, 0.0);
	return normalize(vec2(scene(p + e.xy).x - scene(p - e.xy).x, scene(p + e.yx).x - scene(p - e.yx).x));
}

float soft_shadow(vec2 p, vec2 light) {
	vec2 dir = light - p;
	float dist = length(dir);
	dir /= dist;
	float res = 1.0;
	float t = 0.01;
	for (int i = 0; i < 28; i++) {
		if (t >= dist - 0.02) break;
		float h = sd_occluders(p + dir * t);
		res = min(res, 9.0 * h / t);
		if (res < 0.01) break;
		t += clamp(h, 0.006, 0.08);
	}
	return clamp(res, 0.0, 1.0);
}

float flicker() {
	return 0.86 + 0.1 * noise(vec2(TIME * 3.1, 0.0)) + 0.06 * noise(vec2(TIME * 11.0, 4.0));
}

float light_at(vec2 p) {
	float d = length(p - fire_pos());
	return flicker() / (1.0 + pow(d * 2.3, 2.0));
}

// Rough coursed stone: albedo in rgb, bevel light (-1 to 1) in a.
vec4 stones(vec2 p, vec2 size, vec2 light) {
	vec2 b = p / size;
	b.x += mod(floor(b.y), 2.0) * 0.5 + (hash12(vec2(floor(b.y), 3.0)) - 0.5) * 0.3;
	vec2 cell = floor(b);
	vec2 f = fract(b);
	float wobble = (fbm(p * 50.0) - 0.5) * 0.08;
	vec2 edge = vec2(min(f.x, 1.0 - f.x) * size.x / size.y, min(f.y, 1.0 - f.y)) + wobble;
	float mortar = smoothstep(0.03, 0.1, min(edge.x, edge.y));
	// A rounded face: the slope near each edge points outwards.
	vec2 n = vec2(smoothstep(0.25, 0.0, f.x * size.x / size.y) * -1.0 + smoothstep(0.25, 0.0, (1.0 - f.x) * size.x / size.y),
		smoothstep(0.3, 0.0, f.y) * -1.0 + smoothstep(0.3, 0.0, 1.0 - f.y));
	float bevel = dot(n, normalize(light - p)) * mortar;
	float tone = 0.7 + 0.6 * hash12(cell);
	vec3 stone = vec3(0.17, 0.16, 0.155) * tone * (0.65 + 0.7 * fbm(p * 22.0 + cell));
	stone *= 0.85 + 0.3 * fbm(p * 90.0);
	return vec4(mix(vec3(0.025, 0.02, 0.018), stone, mortar), bevel);
}

// Small fired bricks with pale ash mortar: albedo in rgb, bevel in a.
vec4 firebrick(vec2 p, vec2 light) {
	vec2 size = vec2(0.056, 0.026);
	vec2 b = p / size;
	b.x += mod(floor(b.y), 2.0) * 0.5;
	vec2 cell = floor(b);
	vec2 f = fract(b);
	vec2 edge = vec2(min(f.x, 1.0 - f.x) * size.x / size.y, min(f.y, 1.0 - f.y));
	float mortar = smoothstep(0.05, 0.12, min(edge.x, edge.y) + (fbm(p * 120.0) - 0.5) * 0.05);
	vec2 n = vec2(smoothstep(0.2, 0.0, edge.x) * sign(f.x - 0.5), smoothstep(0.25, 0.0, edge.y) * sign(f.y - 0.5));
	float bevel = dot(n, normalize(light - p)) * mortar;
	float h = hash12(cell + 5.0);
	vec3 brick = mix(vec3(0.36, 0.13, 0.07), vec3(0.24, 0.085, 0.05), h);
	brick = mix(brick, vec3(0.3, 0.2, 0.12), step(0.85, h) * 0.6);
	brick *= 0.7 + 0.55 * fbm(p * 70.0 + cell);
	vec3 ash = vec3(0.2, 0.19, 0.17) * (0.8 + 0.4 * fbm(p * 150.0));
	return vec4(mix(ash, brick, mortar), bevel);
}

// Riveted sheet-iron hood and flue, rusted and sooted towards the top.
vec3 iron_hood(vec2 p, float lit) {
	float pw = 0.085;
	float u = fract((p.x - aspect() + 0.37) / pw + 0.5);
	float seam = smoothstep(0.018, 0.0, min(u, 1.0 - u));
	// Each panel bows out a little, so it sheens down its middle.
	float bow = 1.0 - pow(abs(u - 0.5) * 2.0, 2.0);
	float rust_mask = smoothstep(0.58, 0.72, fbm(p * 16.0 + vec2(3.0, 1.0)));
	vec3 metal = vec3(0.12, 0.115, 0.11) * (0.7 + 0.6 * fbm(p * 45.0));
	metal = mix(metal, vec3(0.24, 0.1, 0.045) * (0.7 + 0.6 * fbm(p * 90.0)), rust_mask);
	float soot = mix(0.35, 1.0, smoothstep(0.05, 0.48, p.y));
	vec3 col = metal * soot * (0.06 + lit * 0.55 * (0.6 + 0.6 * bow));
	col += FIRE * lit * 0.22 * bow * bow * soot * (1.0 - rust_mask * 0.7);
	col *= 1.0 - seam * 0.6;
	// Rivets down every seam and along the hood's lower band.
	float ry = (fract(p.y / 0.05) - 0.5) * 0.05;
	float rivet_seam = smoothstep(0.0035, 0.002, length(vec2(min(u, 1.0 - u) * pw - 0.007, ry)));
	float band = step(abs(p.y - 0.49), 0.012);
	float rivet_band = band * smoothstep(0.0035, 0.002, length(vec2((fract(p.x / 0.035) - 0.5) * 0.035, p.y - 0.49)));
	float rivet = max(rivet_seam, rivet_band);
	col = mix(col, col * 1.5 + FIRE * lit * 0.1, rivet);
	col *= 1.0 - band * 0.25;
	return col;
}

// An oak mantle beam across the hearth.
vec3 mantle(vec2 p) {
	float grain = fbm(vec2(p.x * 5.0, p.y * 160.0));
	vec3 oak = vec3(0.24, 0.14, 0.07) * (0.55 + 0.6 * grain);
	float knot = smoothstep(0.012, 0.0, length((p - vec2(aspect() - 0.5, 0.525)) * vec2(0.6, 1.4)));
	return mix(oak, oak * 0.4, knot);
}

vec3 floor_tex(vec2 p) {
	vec2 b = vec2(p.x / 0.32, (p.y - FLOOR_Y) / 0.05);
	b.x += floor(b.y) * 0.37;
	vec2 f = fract(b);
	float seam = smoothstep(0.0, 0.04, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	return vec3(0.12, 0.1, 0.09) * (0.6 + 0.6 * fbm(p * 14.0)) * mix(0.35, 1.0, seam);
}

vec3 fire_inside(vec2 p) {
	// Coals along the bottom of the opening, flames licking up the back.
	vec2 c = fire_pos();
	vec2 q = p - c;
	float coal_line = smoothstep(0.02, 0.07, q.y);
	float coals = fbm(vec2(p.x * 38.0, p.y * 38.0 + TIME * 0.4));
	vec3 coal = mix(vec3(0.25, 0.03, 0.0), vec3(1.0, 0.55, 0.12), smoothstep(0.35, 0.8, coals));
	float rise = fbm(vec2(p.x * 9.0, p.y * 6.0 + TIME * 1.6));
	float tongue = smoothstep(0.1, -0.08, q.y + (rise - 0.5) * 0.12) * smoothstep(-0.1, 0.05, q.y);
	vec3 flame = mix(vec3(0.7, 0.12, 0.02), vec3(1.0, 0.82, 0.45), tongue * rise);
	// The throat goes dark towards the top, lit from the coals below.
	float throat = smoothstep(-0.1, 0.08, q.y);
	vec3 back = vec3(0.12, 0.03, 0.005) * throat + flame * tongue * 1.6;
	vec3 bed = coal * (1.0 + 0.6 * flicker()) * (0.7 + 0.6 * smoothstep(0.35, 0.9, coals));
	return mix(back, bed, coal_line);
}

vec3 embers(vec2 p) {
	vec3 acc = vec3(0.0);
	vec2 src = fire_pos();
	for (int layer = 0; layer < 2; layer++) {
		float size = 0.045 + float(layer) * 0.02;
		float speed = 0.09 + float(layer) * 0.04;
		vec2 q = p + vec2(sin(p.y * 9.0 + TIME * 0.7 + float(layer)) * 0.012, TIME * speed);
		vec2 cell = floor(q / size);
		vec2 local = fract(q / size) - 0.5;
		float h = hash12(cell + float(layer) * 31.0);
		if (h > 0.82) {
			vec2 at = vec2(hash12(cell + 7.0), hash12(cell + 13.0)) - 0.5;
			float d = length((local - at * 0.7) * size);
			float near = smoothstep(0.5, 0.0, abs(p.x - src.x)) * smoothstep(0.0, 0.25, src.y - p.y + 0.15) * smoothstep(-0.95, 0.0, p.y - src.y);
			float twinkle = 0.6 + 0.4 * sin(TIME * 6.0 + h * 40.0);
			acc += vec3(1.0, 0.62, 0.25) * smoothstep(0.0028, 0.0, d) * near * twinkle * 1.6;
		}
	}
	return acc;
}

void fragment() {
	float r = aspect();
	vec2 p = vec2(UV.x * r, UV.y);
	vec2 light = fire_pos();
	// Heat shimmer over the hearth mouth.
	float shimmer = smoothstep(0.32, 0.0, abs(p.x - light.x)) * smoothstep(0.62, 0.3, p.y) * smoothstep(0.1, 0.4, p.y);
	p.x += (noise(vec2(p.y * 40.0 - TIME * 4.0, p.x * 10.0)) - 0.5) * 0.004 * shimmer;

	float lit = light_at(p);
	vec2 sc = scene(p);
	vec3 col;
	if (sd_opening(p) < 0.0 && p.y < 0.86) {
		col = fire_inside(p);
	} else if (sc.x < 0.0) {
		vec2 n = normal_at(p);
		vec2 to_light = normalize(light - p);
		float facing = max(dot(n, to_light), 0.0);
		float rim = smoothstep(-0.02, 0.0, sc.x) * facing;
		vec3 albedo;
		float spec = 0.0;
		if (sc.y < 1.5) {
			float mouth = smoothstep(0.1, 0.0, sd_opening(p));
			if (p.y > 0.543) {
				vec4 br = firebrick(p, light);
				// Glazed and glowing round the mouth.
				vec3 glaze = mix(br.rgb, br.rgb * vec3(1.6, 1.25, 0.8), mouth);
				col = glaze * (0.07 + lit * 0.7 * (1.0 + br.a * 0.7)) + FIRE * mouth * mouth * 0.45 * flicker();
			} else if (p.y > 0.505) {
				col = mantle(p) * (0.06 + lit * 0.6 * max(dot(n, to_light) * 0.5 + 0.6, 0.0));
			} else {
				col = iron_hood(p, lit);
			}
		} else if (sc.y < 2.5) {
			albedo = vec3(0.15, 0.15, 0.16) * (0.75 + 0.5 * fbm(p * 40.0));
			spec = 1.0;
			col = albedo * (0.06 + lit * 0.55 * max(dot(n, to_light) * 0.5 + 0.5, 0.0));
			// Worn, polished top faces catch both lights.
			float top = smoothstep(-0.018, 0.0, sc.x) * max(-n.y, 0.0);
			col += (FIRE * lit * 0.6 + MOON * 0.08) * top;
		} else {
			float grain = fbm(vec2(p.x * 6.0, p.y * 120.0));
			float rings = 0.5 + 0.5 * sin(p.y * 260.0 + grain * 8.0);
			albedo = vec3(0.26, 0.15, 0.07) * (0.5 + 0.5 * grain + 0.2 * rings);
			// Iron hoops on the quench barrel.
			float bx = aspect() - 1.37;
			float hoop = step(abs(p.x - bx), 0.09) * (step(abs(p.y - 0.75), 0.006) + step(abs(p.y - 0.83), 0.006));
			albedo = mix(albedo, vec3(0.12), clamp(hoop, 0.0, 1.0));
			col = albedo * (0.06 + lit * 0.6 * max(dot(n, to_light) * 0.5 + 0.6, 0.0));
		}
		col += FIRE * rim * rim * lit * (0.7 + spec * 1.4);
	} else if (p.y > FLOOR_Y) {
		float sh = soft_shadow(p, light);
		vec3 base = floor_tex(p);
		col = base * (0.05 + lit * 0.9 * sh);
		// A warm sheen pooling on the floor in front of the hearth.
		col += FIRE * 0.12 * lit * sh * smoothstep(0.1, 0.0, p.y - FLOOR_Y);
	} else {
		float sh = soft_shadow(p, light);
		float ao = mix(0.4, 1.0, smoothstep(0.0, 0.05, sc.x));
		vec4 st = stones(p, vec2(0.13, 0.065), light);
		col = st.rgb * (0.07 + lit * 0.9 * sh * (1.0 + st.a * 0.8)) * ao;
	}

	// Cold moonlight through a high barred window on the left.
	vec2 win = vec2(0.36, 0.17);
	float in_win = step(sd_box(p, win, vec2(0.06, 0.08), 0.01), 0.0);
	float bars = step(0.005, abs(fract((p.x - win.x) / 0.04 + 0.5) - 0.5) * 0.04);
	// Night sky behind the bars: a moon glow in one corner, faint cloud.
	float cloud = fbm(p * 14.0 + vec2(TIME * 0.008, 0.0));
	float glow = smoothstep(0.12, 0.0, length(p - win - vec2(0.03, -0.04)));
	vec3 night = vec3(0.02, 0.03, 0.06) + MOON * (0.12 + 0.25 * glow + 0.1 * cloud);
	col = mix(col, night * bars, in_win);
	float sill = smoothstep(0.012, 0.0, abs(sd_box(p, win, vec2(0.06, 0.08), 0.01)));
	col += MOON * 0.1 * sill;
	vec2 ray_dir = normalize(vec2(0.55, 1.0));
	vec2 rel = p - win;
	float along = dot(rel, ray_dir);
	float across = abs(dot(rel, vec2(-ray_dir.y, ray_dir.x)));
	float shaft = smoothstep(0.075, 0.03, across) * smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.1, along);
	float dust = 0.5 + fbm(p * 7.0 + vec2(TIME * 0.02, -TIME * 0.015));
	col += MOON * shaft * dust * 0.1 * (1.0 - in_win);

	// Smoke drifting up from the hearth, lit from below.
	float smoke = fbm(p * vec2(3.0, 2.2) + vec2(0.0, TIME * 0.06));
	float smoke_mask = smoothstep(0.45, 0.0, abs(p.x - light.x)) * smoothstep(0.75, 0.05, p.y);
	col += FIRE * smoke * smoke_mask * lit * 0.14;
	col += vec3(0.03, 0.028, 0.026) * smoke * smoke_mask;

	col += embers(p);

	col = vec3(1.0) - exp(-col * exposure);
	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 1.1;
	// Keep the left, where the lists sit, a little darker.
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.7, UV.x));
	COLOR = vec4(col, opacity);
}
