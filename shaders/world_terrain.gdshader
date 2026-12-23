shader_type spatial;
// Campaign world ground (WorldClipmap). Each clipmap level is a flat grid
// centred near the camera; the vertex shader lifts it to world_ground().
// Toward its outer edge a level morphs its odd vertices onto the next coarser
// level's grid so the two meet without cracks, and the coarser level discards
// what the finer one already covers.
// Texturing: the surface map's ground layer per map pixel picks a floor-kit
// sheet from ground_albedo; neighbouring pixels blend across a noisy border.
// Steep ground turns to rock, the snow channel lays snow on flat ground.
// Roads (WorldRoadNet) are worn into it, and past the last drawn trees the
// ground takes the colour of its forest.
render_mode cull_back, depth_draw_opaque;

#include "res://shaders/world_height.gdshaderinc"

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
// Slots of the cliff rock and the snow sheet.
uniform int rock_layer = 21;
uniform int snow_layer = 7;
uniform float snow_metres = 8.0;
uniform float rock_metres = 10.0;
uniform vec4 rock_tint : source_color = vec4(0.62, 0.6, 0.58, 1.0);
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
	vec3 t = normalize(vec3(2.0 * e, hx, 0.0));
	vec3 b = normalize(cross(n, t));
	TANGENT = (VIEW_MATRIX * vec4(t, 0.0)).xyz;
	BINORMAL = (VIEW_MATRIX * vec4(-b, 0.0)).xyz;
}

float vn(vec2 p) {
	return world_vnoise(p);
}

void layer_sample(int idx, vec2 xz, inout vec3 col, inout vec3 nrm, float w) {
	if (w <= 0.001) {
		return;
	}
	vec2 uv = xz / layer_metres[idx];
	float slot = float(layer_slot[idx]);
	col += texture(ground_albedo, vec3(uv, slot)).rgb * layer_tint[idx].rgb * w;
	nrm += texture(ground_normal, vec3(uv, slot)).rgb * w;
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

void fragment() {
	vec2 xz = v_abs;
	vec2 tuv = v_world.xz + tex_offset;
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
	vec3 col = vec3(0.0);
	vec3 nrm = vec3(0.0);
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
	layer_sample(l00, tuv, col, nrm, w00);
	layer_sample(l10, tuv, col, nrm, w10);
	layer_sample(l01, tuv, col, nrm, w01);
	layer_sample(l11, tuv, col, nrm, w11);
	// Broad light/dark drifts so the sheets don't read as repeating.
	col *= 0.86 + 0.28 * (vn(xz / 61.0) * 0.65 + vn(xz / 9.0) * 0.35);

	vec4 surf = world_surface_bilinear(xz);
	vec3 n = normalize(v_normal);
	// Rock on steep ground, projected along the slope's facing.
	float rock = smoothstep(0.78, 0.62, n.y + (vn(xz / 7.0) - 0.5) * 0.12);
	if (rock > 0.001) {
		vec2 ax = abs(n.xz) / max(abs(n.x) + abs(n.z), 0.001);
		vec3 rc = texture(ground_albedo, vec3(vec2(tuv.y, v_world.y) / rock_metres, float(rock_layer))).rgb * ax.x
				+ texture(ground_albedo, vec3(vec2(tuv.x, v_world.y) / rock_metres, float(rock_layer))).rgb * ax.y;
		vec3 rn = texture(ground_normal, vec3(vec2(tuv.y, v_world.y) / rock_metres, float(rock_layer))).rgb * ax.x
				+ texture(ground_normal, vec3(vec2(tuv.x, v_world.y) / rock_metres, float(rock_layer))).rgb * ax.y;
		col = mix(col, rc * rock_tint.rgb, rock);
		nrm = mix(nrm, rn, rock);
	}
	// Snow settles on flatter ground.
	float snow = smoothstep(0.25, 0.6, surf.g + (vn(xz / 11.0) - 0.5) * 0.3) * smoothstep(0.55, 0.8, n.y);
	if (snow > 0.001) {
		vec2 suv = tuv / snow_metres;
		col = mix(col, texture(ground_albedo, vec3(suv, float(snow_layer))).rgb * vec3(1.02, 1.04, 1.08), snow);
		nrm = mix(nrm, texture(ground_normal, vec3(suv, float(snow_layer))).rgb, snow);
	}
	float cam = length(VERTEX);
	// Forest seen from beyond the last drawn trees.
	vec4 wood = layer_forest[l00] * w00 + layer_forest[l10] * w10 + layer_forest[l01] * w01 + layer_forest[l11] * w11;
	float cover = wood.a * smoothstep(forest_far * 0.72, forest_far, cam) * (1.0 - rock) * (1.0 - smoothstep(0.4, 0.75, surf.g))
			* smoothstep(0.1, 0.45, vn(xz / 170.0 + vec2(31.0, 0.0)) + wood.a * 0.5);
	if (cover > 0.001) {
		vec3 leaf = wood.rgb / max(w00 + w10 + w01 + w11, 0.001) * (0.55 + 0.9 * vn(xz / 19.0));
		col = mix(col, leaf, cover);
	}
	if (has_roads) {
		// Packed earth with two wheel ruts and a ragged grassy edge.
		float rd = road_distance(xz) + (vn(xz / 3.1) - 0.5) * 1.3 + (vn(xz / 0.9) - 0.5) * 0.4;
		float wide = max(road_half, cam * 0.0016);
		float bed = 1.0 - smoothstep(wide - 0.5, wide + 0.7, rd);
		if (bed > 0.001) {
			vec3 earth = texture(road_albedo, tuv / 5.0).rgb * vec3(0.95, 0.86, 0.74);
			float rut = 1.0 - smoothstep(0.25, 0.7, abs(rd - 1.35));
			earth *= (0.85 + 0.3 * vn(xz / 5.7)) * (1.0 - 0.28 * rut * (1.0 - smoothstep(60.0, 160.0, cam)));
			float k = bed * (1.0 - snow * 0.45);
			col = mix(col, earth, k);
			nrm = mix(nrm, texture(road_normal, tuv / 5.0).rgb, k);
		}
	}
	// River banks read wet; the sea floor is darker and greener.
	col *= 1.0 - smoothstep(0.05, 0.5, surf.a) * 0.35;
	if (v_world.y < 0.0) {
		col *= sea_floor_tint.rgb;
	}
	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.92 - snow * 0.25;
	SPECULAR = 0.3;
}
