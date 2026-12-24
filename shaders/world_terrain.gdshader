shader_type spatial;
// Campaign world ground (WorldClipmap). Each clipmap level is a flat grid
// centred near the camera; the vertex shader lifts it to world_ground().
// Toward its outer edge a level morphs its odd vertices onto the next coarser
// level's grid so the two meet without cracks, and the coarser level discards
// what the finer one already covers.
// Texturing: the surface map's ground layer per map pixel picks a floor-kit
// sheet from ground_albedo; neighbouring pixels meet along a noisy border where
// the higher parts of each sheet win (ground_height). Steep ground turns to that
// region's own rock, projected from the side; the snow channel lays snow on flatter
// ground and rock ledges. Near the camera the sheets get parallax and fine grit.
// Bumps are gathered as a world-space tilt, since each projection has its own axes.
// Water past the fine levels is painted on here (world_water.gdshader does the rest).
// Roads (WorldRoadNet) are worn into it, and past the last drawn trees the
// ground takes the colour of its forest.
render_mode cull_back, depth_draw_opaque;

#include "res://shaders/world_height.gdshaderinc"
#include "res://shaders/world_water_level.gdshaderinc"

uniform vec2 level_center;
uniform float spacing = 1.0;
uniform float level_half = 96.0;
uniform float morph_start = 80.0;
uniform bool has_inner = false;
uniform vec2 inner_center;
uniform float inner_half = 0.0;

uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Per ground layer: its slot in the texture arrays, tint and sheet size.
uniform int layer_slot[24];
uniform vec4 layer_tint[24];
uniform float layer_metres[24];
// Height sheets in the same slots: 1 = highest.
uniform sampler2DArray ground_height : filter_linear_mipmap_anisotropic, repeat_enable;
// Slot of each ground layer's cliff rock, and of the snow sheet.
uniform int layer_rock[24];
uniform int snow_layer = 7;
uniform float snow_metres = 8.0;
// Rock sheet size near the camera and far off, where the small one would repeat.
// Both, like every sheet size, divide WorldClipmap.TEX_PERIOD.
uniform float rock_metres = 10.0;
uniform float rock_metres_far = 50.0;
uniform vec4 rock_tint : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform float parallax_depth = 0.04;
uniform float parallax_fade = 14.0;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_strength = 0.5;
uniform float detail_fade = 9.0;
uniform vec4 sea_floor_tint : source_color = vec4(0.55, 0.6, 0.58, 1.0);

// Cave mouths (CaveSystem.hole()): the ground is cut away inside each mouth
// tunnel, above its floor. Local coordinates; WorldClipmap.set_holes().
const int MAX_HOLES = 8;
uniform int hole_count = 0;
uniform vec4 hole_a[MAX_HOLES];      // xyz start, w radius
uniform vec4 hole_b[MAX_HOLES];      // xyz end
uniform vec2 hole_floor[MAX_HOLES];  // floor height at start, end

// Roads: 1 + two nearby segments per map pixel (two bytes each), and the segments
// (start, end - start, world metres).
uniform sampler2D road_index : filter_nearest, repeat_disable;
uniform sampler2D road_segments : filter_nearest, repeat_disable;
uniform sampler2D road_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_roads = false;
uniform float road_half = 3.2;
// Town paving (tools/blender/paving_textures.py): one sheet a layer. Sheets: 0 setts, 1 fan setts,
// 2 herringbone brick, 3 cobbles, 4 slag blocks, 5 deck slabs, 6 clinker, 7 flags, 8 cut stone,
// 9 buff brick, 10 broken flags, 11 tread plate, 12 furrows, 13 cart track.
uniform sampler2DArray paving_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray paving_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray paving_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D town_style : filter_nearest, repeat_disable;     // TownGround.KINDS, one a metre
// Per kind: carriageway sheet, metres it covers, pavement sheet, metres it covers.
const vec4 PAVING[9] = vec4[](vec4(0.0, 2.0, 7.0, 4.0), vec4(1.0, 3.0, 8.0, 3.4), vec4(2.0, 2.0, 9.0, 2.4), vec4(3.0, 2.4, 10.0, 4.0),
		vec4(4.0, 2.2, 5.0, 3.6), vec4(5.0, 4.0, 5.0, 4.0), vec4(6.0, 3.6, 11.0, 2.6), vec4(12.0, 4.0, 12.0, 4.0), vec4(13.0, 5.0, 13.0, 5.0));
const vec3 KERB[9] = vec3[](vec3(0.40, 0.385, 0.36), vec3(0.50, 0.47, 0.41), vec3(0.42, 0.37, 0.30), vec3(0.33, 0.33, 0.31),
		vec3(0.20, 0.20, 0.21), vec3(0.30, 0.30, 0.30), vec3(0.085, 0.048, 0.034), vec3(0.2), vec3(0.3));
// Leaf colour and tree cover per ground layer, and where drawn trees end.
uniform vec4 layer_forest[24];
uniform float forest_far = 1800.0;

varying vec3 v_world;
varying vec2 v_abs;
varying vec3 v_normal;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 rel = wp.xz - level_center;
	float cheb = max(abs(rel.x), abs(rel.y));
	float morph = clamp((cheb - morph_start) / max(level_half - spacing - morph_start, 0.001), 0.0, 1.0);
	vec2 odd = mod(round(rel / spacing), 2.0);
	vec2 local = wp.xz - odd * spacing * morph;
	vec2 xz = local + world_offset;
	float e = max(spacing, 1.0);
	float h = world_ground(xz);
	float hx = world_ground(xz + vec2(e, 0.0)) - world_ground(xz - vec2(e, 0.0));
	float hz = world_ground(xz + vec2(0.0, e)) - world_ground(xz - vec2(0.0, e));
	vec3 n = normalize(vec3(-hx, 2.0 * e, -hz));
	VERTEX.xz -= odd * spacing * morph;
	VERTEX.y = h;
	v_world = vec3(local.x, h, local.y);
	v_abs = xz;
	v_normal = n;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

float vn(vec2 p) {
	return world_vnoise(p);
}

// A normal map texel as a slope along +u and up the sheet (-v).
vec2 tilt_of(vec2 rg) {
	vec2 t = rg * 2.0 - 1.0;
	return t / sqrt(max(1.0 - dot(t, t), 0.1));
}

void layer_sample(int idx, vec2 xz, vec2 dx, vec2 dy, inout vec3 col, inout vec3 tilt, float w) {
	if (w <= 0.001) {
		return;
	}
	float m = layer_metres[idx];
	vec3 uv = vec3(xz / m, float(layer_slot[idx]));
	col += textureGrad(ground_albedo, uv, dx / m, dy / m).rgb * layer_tint[idx].rgb * w;
	vec2 t = tilt_of(textureGrad(ground_normal, uv, dx / m, dy / m).rg);
	tilt += vec3(t.x, 0.0, -t.y) * w;
}

float layer_height(int idx, vec2 xz, vec2 dx, vec2 dy) {
	float m = layer_metres[idx];
	return textureGrad(ground_height, vec3(xz / m, float(layer_slot[idx])), dx / m, dy / m).r;
}

// One rock sheet seen from the side: p = along the face, down. `along` is the world
// direction of the first.
void rock_side(float slot, vec2 p, vec2 dx, vec2 dy, vec3 along, float m, float w, inout vec3 col, inout vec3 tilt, inout float h) {
	if (w <= 0.01) {
		return;
	}
	vec3 uv = vec3(p / m, slot);
	col += textureGrad(ground_albedo, uv, dx / m, dy / m).rgb * w;
	vec2 t = tilt_of(textureGrad(ground_normal, uv, dx / m, dy / m).rg);
	tilt += (along * t.x + vec3(0.0, t.y, 0.0)) * w;
	h += textureGrad(ground_height, uv, dx / m, dy / m).r * w;
}

// How far the ground sheet shifts under the view ray `v`, in metres (steep parallax
// with a linear refine).
vec2 ground_parallax(int idx, vec2 xz, vec2 dx, vec2 dy, vec3 v, float facing, float depth_m) {
	float layers = mix(18.0, 7.0, facing);
	float stride = 1.0 / layers;
	vec2 delta = v.xz / max(facing, 0.12) * depth_m * stride;
	float depth = 0.0;
	vec2 p = xz;
	float surface = 1.0 - layer_height(idx, p, dx, dy);
	float before = surface;
	for (int i = 0; i < 18 && depth < surface; i++) {
		before = surface - depth;
		p -= delta;
		depth += stride;
		surface = 1.0 - layer_height(idx, p, dx, dy);
	}
	float after = surface - depth;
	return p + delta * clamp(after / min(after - before, -0.0001), 0.0, 1.0) - xz;
}

// Metres to the nearest road, up to about 40; far away otherwise.
float road_distance(vec2 xz) {
	ivec2 ii = ivec2(floor(world_pixel(xz)));
	float best = 1e6;
	int seen = 0;
	for (int k = 0; k < 8; k++) {
		vec4 four = texelFetch(road_index, world_wrap(ii + ivec2((k >> 1) & 1, k >> 2)), 0);
		vec2 two = (k & 1) == 0 ? four.rg : four.ba;
		int id = int(two.r * 255.0 + 0.5) + int(two.g * 255.0 + 0.5) * 256;
		if (id == 0 || id == seen) {
			continue;
		}
		seen = id;
		// Its neighbours along the road too: a short piece in a bend can be nearest to no pixel's middle.
		for (int at = max(id - 2, 0); at <= id; at++) {
			vec4 s = texelFetch(road_segments, ivec2(at % 1024, at / 1024), 0);
			vec2 ap = xz - s.xy;
			ap.x -= round(ap.x / (world_px.x * world_mpp)) * world_px.x * world_mpp;
			best = min(best, length(ap - s.zw * clamp(dot(ap, s.zw) / max(dot(s.zw, s.zw), 0.001), 0.0, 1.0)));
		}
	}
	return best;
}

// The paving's kind: whichever weighs most among the four samples round a spot.
int town_kind(vec2 xz) {
	vec2 p = xz - town_at;
	float w = world_px.x * world_mpp;
	p.x -= round((p.x - float(town_size.x) * 0.5) / w) * w;
	ivec2 i = ivec2(floor(p));
	vec2 t = p - vec2(i);
	float near[9] = float[](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
	near[int(texelFetch(town_style, i, 0).r * 255.0 + 0.5)] += (1.0 - t.x) * (1.0 - t.y);
	near[int(texelFetch(town_style, i + ivec2(1, 0), 0).r * 255.0 + 0.5)] += t.x * (1.0 - t.y);
	near[int(texelFetch(town_style, i + ivec2(0, 1), 0).r * 255.0 + 0.5)] += (1.0 - t.x) * t.y;
	near[int(texelFetch(town_style, i + ivec2(1, 1), 0).r * 255.0 + 0.5)] += t.x * t.y;
	int best = 0;
	for (int k = 1; k < 9; k++) {
		if (near[k] > near[best]) {
			best = k;
		}
	}
	return best;
}

void fragment() {
	bool far_water = false;
	vec2 xz = v_abs;
	vec2 tuv = v_world.xz + tex_offset;
	vec3 pdx = dFdx(v_world);
	vec3 pdy = dFdy(v_world);
	if (has_inner) {
		vec2 d = abs(v_world.xz - inner_center);
		if (max(d.x, d.y) < inner_half - 0.02) {
			discard;
		}
	}
	for (int i = 0; i < hole_count; i++) {
		vec3 a = hole_a[i].xyz;
		vec3 ab = hole_b[i].xyz - a;
		float t = clamp(dot(v_world - a, ab) / dot(ab, ab), 0.0, 1.0);
		if (length(v_world - a - ab * t) < hole_a[i].w && v_world.y > mix(hole_floor[i].x, hole_floor[i].y, t) + 0.05) {
			discard;
		}
	}
	// Rivers, lakes and coasts beyond the fine levels: the meshes are too coarse to meet along
	// a bank, so the water that belongs at this pixel is painted on the ground.
	if (spacing >= 4.0) {
		float over = water_level(xz);
		if (over > v_world.y - spacing * 2.0) {
			float deep = over - world_ground(xz);
			if (deep > 0.0) {
				vec2 rip = vec2(vn(xz / 6.0 + TIME * 0.2), vn(xz / 6.0 + 9.0 - TIME * 0.2)) - 0.5;
				rip *= 0.12 * (1.0 - smoothstep(300.0, 1500.0, length(VERTEX)));
				ALBEDO = mix(water_body(deep), vec3(0.3, 0.27, 0.2), exp(-deep * 2.5) * 0.6);
				NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(rip.x, 1.0, rip.y)), 0.0)).xyz);
				ROUGHNESS = 0.16;
				SPECULAR = 0.6;
				far_water = true;
			}
		}
	}
	if (!far_water) {
	// Ground layers of the four nearest map pixels, with a ragged border.
	vec2 jitter = vec2(vn(xz / 23.0), vn(xz / 23.0 + 17.3)) - 0.5;
	vec2 uv = world_pixel(xz + jitter * world_mpp * 1.4);
	vec2 i = floor(uv);
	vec2 t = smoothstep(0.15, 0.85, uv - i);
	ivec2 ii = ivec2(i);
	int l00 = int(texelFetch(world_surface, world_wrap(ii), 0).r * 255.0 + 0.5);
	int l10 = int(texelFetch(world_surface, world_wrap(ii + ivec2(1, 0)), 0).r * 255.0 + 0.5);
	int l01 = int(texelFetch(world_surface, world_wrap(ii + ivec2(0, 1)), 0).r * 255.0 + 0.5);
	int l11 = int(texelFetch(world_surface, world_wrap(ii + ivec2(1, 1)), 0).r * 255.0 + 0.5);
	float w00 = (1.0 - t.x) * (1.0 - t.y);
	float w10 = t.x * (1.0 - t.y);
	float w01 = (1.0 - t.x) * t.y;
	float w11 = t.x * t.y;
	// Same layer twice: add the weights so it is sampled once.
	if (l10 == l00) { w00 += w10; w10 = 0.0; }
	if (l01 == l00) { w00 += w01; w01 = 0.0; }
	if (l11 == l00) { w00 += w11; w11 = 0.0; }
	if (l01 == l10) { w10 += w01; w01 = 0.0; }
	if (l11 == l10) { w10 += w11; w11 = 0.0; }
	if (l11 == l01) { w01 += w11; w11 = 0.0; }
	float cam = length(VERTEX);
	vec3 n = normalize(v_normal);
	int ids[4] = { l00, l10, l01, l11 };
	float ws[4] = { w00, w10, w01, w11 };
	int main_layer = l00;
	float main_w = w00;
	for (int k = 1; k < 4; k++) {
		if (ws[k] > main_w) {
			main_w = ws[k];
			main_layer = ids[k];
		}
	}
	// Relief underfoot, from the strongest sheet.
	vec2 guv = tuv;
	float near = 1.0 - smoothstep(parallax_fade * 0.5, parallax_fade, cam);
	if (near > 0.0 && n.y > 0.7 && town_sample(xz).a < 0.0) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - v_world);
		float facing = dot(v, n);
		if (facing > 0.02) {
			guv += ground_parallax(main_layer, tuv, pdx.xz, pdy.xz, v, facing, parallax_depth * near * smoothstep(0.7, 0.8, n.y));
		}
	}
	// Where sheets meet, the higher parts of each show through.
	float gh = 0.5;
	if (main_w < 0.999) {
		float hs[4];
		float top = 0.0;
		for (int k = 0; k < 4; k++) {
			hs[k] = 0.0;
			if (ws[k] > 0.001) {
				hs[k] = layer_height(ids[k], guv, pdx.xz, pdy.xz);
				top = max(top, ws[k] + hs[k] * 0.6 * min(ws[k] * 5.0, 1.0));
			}
		}
		float sum = 0.0;
		for (int k = 0; k < 4; k++) {
			if (ws[k] > 0.001) {
				ws[k] = max(ws[k] + hs[k] * 0.6 * min(ws[k] * 5.0, 1.0) - top + 0.18, 0.0);
				sum += ws[k];
			}
		}
		gh = 0.0;
		for (int k = 0; k < 4; k++) {
			ws[k] /= sum;
			gh += hs[k] * ws[k];
		}
	} else {
		gh = layer_height(main_layer, guv, pdx.xz, pdy.xz);
	}
	vec4 surf = world_surface_bilinear(xz);
	// Steep ground is rock, its edge following the bumps of both.
	float rock = smoothstep(0.78, 0.66, n.y + (vn(xz / 7.0) - 0.5) * 0.12);
	vec3 rc = vec3(0.0);
	vec3 rt = vec3(0.0);
	float rh = 0.0;
	if (rock > 0.001) {
		vec2 ax = pow(abs(n.xz), vec2(4.0));
		ax /= max(ax.x + ax.y, 0.0001);
		vec2 px = vec2(tuv.y, -v_world.y);
		vec2 pz = vec2(tuv.x, -v_world.y);
		vec2 dxx = vec2(pdx.z, -pdx.y);
		vec2 dyx = vec2(pdy.z, -pdy.y);
		vec2 dxz = vec2(pdx.x, -pdx.y);
		vec2 dyz = vec2(pdy.x, -pdy.y);
		float far = smoothstep(25.0, 90.0, cam);
		for (int k = 0; k < 4; k++) {
			float slot = float(layer_rock[ids[k]]);
			float a = ws[k] * (1.0 - far);
			float b = ws[k] * far;
			rock_side(slot, px, dxx, dyx, vec3(0.0, 0.0, 1.0), rock_metres, a * ax.x, rc, rt, rh);
			rock_side(slot, pz, dxz, dyz, vec3(1.0, 0.0, 0.0), rock_metres, a * ax.y, rc, rt, rh);
			rock_side(slot, px, dxx, dyx, vec3(0.0, 0.0, 1.0), rock_metres_far, b * ax.x, rc, rt, rh);
			rock_side(slot, pz, dxz, dyz, vec3(1.0, 0.0, 0.0), rock_metres_far, b * ax.y, rc, rt, rh);
		}
		// Beds of lighter and darker stone, too broad for the sheet to repeat.
		rc *= 0.74 + 0.36 * vn(vec2(dot(xz, vec2(0.7)) / 140.0, v_world.y / 7.0)) + 0.16 * vn(vec2(dot(xz, vec2(0.7, -0.7)) / 40.0, v_world.y / 2.3));
		rock = smoothstep(0.3, 0.7, rock + (rh - gh) * 2.0 * rock * (1.0 - rock));
	}
	vec3 col = vec3(0.0);
	vec3 tilt = vec3(0.0);
	if (rock < 0.999) {
		for (int k = 0; k < 4; k++) {
			layer_sample(ids[k], guv, pdx.xz, pdy.xz, col, tilt, ws[k]);
		}
		float farm = town_farm(town_sample(xz));
		if (farm > 0.001) {
			vec3 fc = vec3(0.0);
			vec3 ft = vec3(0.0);
			layer_sample(farm_layer, guv, pdx.xz, pdy.xz, fc, ft, 1.0);
			col = mix(col, fc, farm);
			tilt = mix(tilt, ft, farm);
		}
	}
	col = mix(col, rc * rock_tint.rgb, rock);
	tilt = mix(tilt, rt, rock);
	// Broad light/dark drifts so the sheets don't read as repeating.
	col *= 0.86 + 0.28 * (vn(xz / 61.0) * 0.65 + vn(xz / 9.0) * 0.35);
	// Snow lies on flatter ground and on ledges of the rock, filling hollows first.
	float snow = smoothstep(0.25, 0.6, surf.g + (vn(xz / 11.0) - 0.5) * 0.3);
	if (snow > 0.001) {
		float up = mix(n.y, normalize(n + tilt).y, 0.6) + (vn(xz / 7.0) - 0.5) * 0.1;
		snow *= smoothstep(0.64, 0.8, up);
		snow = smoothstep(0.3, 0.7, snow + (0.5 - mix(gh, rh, rock)) * 1.6 * snow * (1.0 - snow));
	}
	if (snow > 0.001) {
		vec3 suv = vec3(guv / snow_metres, float(snow_layer));
		vec2 st = tilt_of(textureGrad(ground_normal, suv, pdx.xz / snow_metres, pdy.xz / snow_metres).rg);
		col = mix(col, textureGrad(ground_albedo, suv, pdx.xz / snow_metres, pdy.xz / snow_metres).rgb * vec3(1.02, 1.04, 1.08), snow);
		tilt = mix(tilt, vec3(st.x, 0.0, -st.y), snow);
	}
	// Forest seen from beyond the last drawn trees.
	vec4 wood = layer_forest[l00] * w00 + layer_forest[l10] * w10 + layer_forest[l01] * w01 + layer_forest[l11] * w11;
	float cover = wood.a * smoothstep(forest_far * 0.72, forest_far, cam) * (1.0 - rock) * (1.0 - smoothstep(0.4, 0.75, surf.g))
			* smoothstep(0.1, 0.45, vn(xz / 170.0 + vec2(31.0, 0.0)) + wood.a * 0.5);
	if (cover > 0.001) {
		vec3 leaf = wood.rgb / max(w00 + w10 + w01 + w11, 0.001) * (0.55 + 0.9 * vn(xz / 19.0));
		col = mix(col, leaf, cover);
	}
	vec4 town = town_sample(xz);
	if (has_roads && town.a < 0.6) {
		// Packed earth with two wheel ruts and a ragged grassy edge.
		float rd = road_distance(xz) + (vn(xz / 3.1) - 0.5) * 1.3 + (vn(xz / 0.9) - 0.5) * 0.4;
		float wide = max(road_half, cam * 0.0016);
		float bed = 1.0 - smoothstep(wide - 0.5, wide + 0.7, rd);
		if (bed > 0.001) {
			vec3 earth = textureGrad(road_albedo, tuv / 5.0, pdx.xz / 5.0, pdy.xz / 5.0).rgb * vec3(0.95, 0.86, 0.74);
			float rut = 1.0 - smoothstep(0.25, 0.7, abs(rd - 1.35));
			earth *= (0.85 + 0.3 * vn(xz / 5.7)) * (1.0 - 0.28 * rut * (1.0 - smoothstep(60.0, 160.0, cam)));
			float k = bed * (1.0 - snow * 0.45);
			col = mix(col, earth, k);
			vec2 rt2 = tilt_of(textureGrad(road_normal, tuv / 5.0, pdx.xz / 5.0, pdy.xz / 5.0).rg);
			tilt = mix(tilt, vec3(rt2.x, 0.0, -rt2.y), k);
		}
	}
	float paved = 0.0;
	float gloss = 0.0;
	if (town.g > 0.001) {
		// Trodden earth round the houses, then the paving with a broken edge.
		vec3 earth = textureGrad(road_albedo, tuv / 5.0, pdx.xz / 5.0, pdy.xz / 5.0).rgb * vec3(0.82, 0.74, 0.65);
		col = mix(col, earth * (0.8 + 0.4 * vn(xz / 5.7)), town.g * (1.0 - rock) * smoothstep(-16.0, -3.0, town.a * (1.0 + 3.0 * town_farm(town)) + (vn(xz / 4.0) - 0.5) * 6.0) * 0.85);
		paved = smoothstep(-0.1, 0.15, town.a + (vn(xz / 0.8) - 0.5) * 0.35);
		if (paved > 0.001) {
			float way = smoothstep(-0.04, 0.04, town.b);
			int kind = town_kind(xz);
			vec4 lay = PAVING[kind];
			vec2 wx = pdx.xz / lay.y, wy = pdy.xz / lay.y, sx = pdx.xz / lay.w, sy = pdy.xz / lay.w;
			vec3 wp = vec3(tuv / lay.y, lay.x), sp = vec3(tuv / lay.w, lay.z);
			vec3 s = textureGrad(paving_albedo, wp, wx, wy).rgb;
			vec3 f = textureGrad(paving_albedo, sp, sx, sy).rgb;
			vec2 sn = tilt_of(textureGrad(paving_normal, wp, wx, wy).rg);
			vec2 fn = tilt_of(textureGrad(paving_normal, sp, sx, sy).rg);
			float so = textureGrad(paving_orm, wp, wx, wy).r;
			float fo = textureGrad(paving_orm, sp, sx, sy).r;
			vec3 stone = mix(f * fo, s * so, way);
			// A pale kerb with a dark gutter on the street side.
			float line = max(fwidth(town.b), 0.001);
			float kerb = smoothstep(-0.30 - line, -0.30 + line, town.b) * (1.0 - smoothstep(-line, line, town.b)) * (1.0 - smoothstep(40.0, 120.0, cam));
			stone = mix(stone, KERB[kind] * (0.75 + 0.4 * vn(xz * 3.0)), kerb * 0.8);
			stone *= 1.0 - 0.45 * smoothstep(0.5, 0.02, town.b) * step(0.0, town.b);
			stone *= 0.78 + 0.36 * vn(xz / 6.3);
			// Worn, damp and relaid patches, so no street shows its sheet repeating.
			stone *= mix(vec3(1.0), vec3(0.72, 0.74, 0.70), smoothstep(0.55, 0.8, vn(xz / 13.0 + vec2(7.0, 3.0))) * 0.8);
			stone *= mix(vec3(1.0), vec3(1.22, 1.15, 1.05), smoothstep(0.6, 0.85, vn(xz / 8.7 + vec2(41.0, 19.0))) * 0.7);
			vec2 pt = mix(fn, sn, way) * (1.0 - kerb);
			col = mix(col, stone, paved * (1.0 - snow * 0.6));
			tilt = mix(tilt, vec3(pt.x, 0.0, -pt.y), paved);
			gloss = paved * way * smoothstep(0.45, 0.75, vn(xz / 3.7)) * 0.3;
		}
	}
	// Grit too fine for the sheets.
	float grit = detail_strength * (1.0 - smoothstep(detail_fade * 0.4, detail_fade, cam)) * (1.0 - paved);
	if (grit > 0.0) {
		bool x_face = abs(n.x) > abs(n.z);
		vec2 gt = rock < 0.5 ? tuv : vec2(x_face ? tuv.y : tuv.x, -v_world.y);
		vec2 gx = rock < 0.5 ? pdx.xz : vec2(x_face ? pdx.z : pdx.x, -pdx.y);
		vec2 gy = rock < 0.5 ? pdy.xz : vec2(x_face ? pdy.z : pdy.x, -pdy.y);
		vec2 d = tilt_of(textureGrad(detail_normal, gt, gx, gy).rg) * grit;
		tilt += rock < 0.5 ? vec3(d.x, 0.0, -d.y) : vec3(x_face ? 0.0 : d.x, d.y, x_face ? d.x : 0.0);
	}
	// River banks read wet; the sea floor is darker and greener.
	col *= 1.0 - smoothstep(0.05, 0.5, surf.a) * 0.35;
	if (v_world.y < 0.0) {
		col *= sea_floor_tint.rgb;
	}
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tilt), 0.0)).xyz);
	ROUGHNESS = 0.92 - snow * 0.25 - gloss;
	SPECULAR = 0.3;
	}
}
