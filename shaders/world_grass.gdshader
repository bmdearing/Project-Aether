shader_type spatial;
// Grass of the Campaign world (WorldGrass). Every tile of the field round the camera
// is the same mesh of flat blades; this shader stands them on world_ground() and turns
// each into one of the grass kinds (WorldGrass.KINDS) that its ground layer grows
// (MIXES), in drifts of their own. Roads, paving, yards, water, rock and deep snow stay
// bare. With distance the tufts thin out and widen, and the last ones sink into the
// ground, whose own colour every blade starts from.
// Mesh: VERTEX.xz root in the tile, VERTEX.y 0-1 up the blade, UV.x side (-1..1),
// UV2 middle of its tuft, COLOR four rolls of the blade, CUSTOM0.x rank of its tuft
// (0-1: tufts of low rank stand furthest off).
render_mode cull_disabled;

#include "res://shaders/world_height.gdshaderinc"

const int KINDS = 20;
const int LAYERS = 24;
const float TILE = 8.0;
const float GOLDEN = 6.2831853;

// Per kind. shape: height, width, arch (how far the tip leans, of its height), spread of the tuft.
// head: 0 = none, 1 = seed head, 2 = bloom; its width; share of blades that carry one; blades a tuft (0-1).
uniform vec4 kind_shape[KINDS];
uniform vec4 kind_head[KINDS];
// Tip colour, alpha = how much of it shows over the ground's own colour; the heads' two colours.
uniform vec4 kind_tip[KINDS];
uniform vec4 kind_head_a[KINDS];
uniform vec4 kind_head_b[KINDS];
// Per ground layer: four kinds and how much of each.
uniform vec4 layer_kinds[LAYERS];
uniform vec4 layer_share[LAYERS];
uniform int wet_kind = 0;

uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform int layer_slot[LAYERS];
uniform vec4 layer_tint[LAYERS];
uniform float layer_metres[LAYERS];

// Ground, cover and height of the grass, a texel a metre (world_grass_field.gdshader).
uniform sampler2D field : filter_nearest, repeat_disable;
uniform vec2 field_at;
uniform float base_height;

// The field is centred on the player, whichever camera draws it.
uniform vec3 feet;
uniform float reach = 110.0;
// Share of the tufts grown at all (Settings > Graphics > Grass).
uniform float density = 1.0;
uniform float wind = 1.0;

varying vec3 v_col;
varying vec3 v_normal;
varying float v_t;

// Share of the tufts still standing this far off. The meshes of the outer tiles hold
// only the tufts this leaves (WorldGrass.LODS).
float standing(float d) {
	return mix(mix(1.0, 0.27, smoothstep(9.0, 22.0, d)), 0.083, smoothstep(26.0, 52.0, d));
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	ivec2 tile = ivec2(round((origin.xz + world_offset) / TILE));
	float t = VERTEX.y;
	float side = UV.x;
	vec4 roll = COLOR;
	float rank = CUSTOM0.x;
	// The same tuft of every tile is somewhere else, and something else.
	ivec2 cell = tile * 64 + ivec2(floor(UV2 * 8.0));
	float ra = world_hash(cell);
	float rb = world_hash(cell + ivec2(7919, 104));
	float rc = world_hash(cell + ivec2(-3571, 6007));
	vec2 local = origin.xz + UV2 + (vec2(ra, rb) - 0.5) * 0.7;
	vec2 xz = local + world_offset;
	float dist = distance(local, feet.xz);
	float keep = standing(dist) * density;
	bool grown = rank < keep && dist < reach;
	vec3 at = vec3(local.x, -1000.0, local.y);
	v_col = vec3(0.0);
	v_normal = vec3(0.0, 1.0, 0.0);
	v_t = t;
	if (grown) {
		vec2 fp = local - field_at;
		ivec2 fi = ivec2(floor(fp));
		vec2 ft = fp - vec2(fi);
		vec4 f00 = texelFetch(field, fi, 0);
		vec4 f10 = texelFetch(field, fi + ivec2(1, 0), 0);
		vec4 f01 = texelFetch(field, fi + ivec2(0, 1), 0);
		vec4 f11 = texelFetch(field, fi + ivec2(1, 1), 0);
		vec4 f = mix(mix(f00, f10, ft.x), mix(f01, f11, ft.x), ft.y);
		grown = ra * 0.999 < f.g;
		if (grown) {
			float g = f.r + base_height;
			vec3 n = normalize(vec3(-mix(f10.r - f00.r, f11.r - f01.r, ft.y), 1.0, -mix(f01.r - f00.r, f11.r - f10.r, ft.x)));
			int about = int(f00.a + 0.5);
			int layer = about & 31;
			bool rush = (about & 32) != 0;
			float snow = float(about >> 6) / 15.0;
			float tall = f.b * mix(0.75, 1.2, rc);
			// Kinds grow in drifts: the one whose own noise stands highest here, by its share.
			int kind = wet_kind;
			if (!rush) {
				float best = -1.0;
				for (int k = 0; k < 4; k++) {
					float share = layer_share[layer][k];
					if (share <= 0.0) {
						continue;
					}
					float id = layer_kinds[layer][k];
					float drift = world_vnoise(xz / (5.0 + 1.7 * float(k)) + vec2(id * 13.7, id * -7.1));
					float win = (drift + world_hash(cell + ivec2(k * 911 + 17, k * 353)) * 0.45) * (0.35 + share);
					if (win > best) {
						best = win;
						kind = int(id);
					}
				}
			}
			vec4 shape = kind_shape[kind];
			vec4 head = kind_head[kind];
			bool headed = head.x > 0.5 && roll.r < head.z;
			// Blades past a tuft's count lie down; far tufts are few and wide.
			float thin = 0.88 / sqrt(standing(dist) * mix(density, 1.0, 0.5));
			float height = shape.x * tall * mix(0.6, 1.0, roll.g) * (headed ? 1.12 : (head.x > 0.5 ? 0.72 : 1.0));
			height *= 1.0 - smoothstep(reach * 0.62, reach, dist + (rb - 0.5) * 14.0);
			height *= step(roll.a, head.w + 0.001);
			// Grow back in as the density rises, instead of popping.
			height *= smoothstep(0.0, 0.12, (keep - rank) / keep);
			float yaw = roll.b * GOLDEN;
			vec2 out_dir = vec2(cos(yaw), sin(yaw));
			vec2 foot = (VERTEX.xz - UV2) * shape.w;
			vec2 lean = out_dir * mix(0.35, 1.0, roll.r) * shape.z;
			// Gusts cross the field; each blade trembles a little on its own.
			float gust = world_vnoise(xz / 13.0 - vec2(0.9, 0.35) * TIME * 0.55);
			vec2 blow = vec2(0.93, 0.36) * (gust * gust * 0.55 + sin(TIME * 2.6 + roll.r * 20.0 + xz.x * 0.4) * 0.05) * wind;
			lean += blow * mix(0.6, 1.1, roll.g);
			// Parted by whoever walks through it.
			vec2 off = local + foot - feet.xz;
			float near = (1.0 - smoothstep(0.25, 0.95, length(off))) * (1.0 - smoothstep(0.5, 1.5, abs(feet.y - g)));
			lean += off / max(length(off), 0.05) * near * 1.1;
			height *= 1.0 - near * 0.45;
			float l = length(lean);
			lean *= min(l, 1.5) / max(l, 0.001);
			float rise = 1.0 / sqrt(1.0 + dot(lean, lean) * 0.8);
			vec3 p = vec3(lean.x * t * t, t * (1.0 - 0.18 * t * min(l, 1.0)), lean.y * t * t) * height * rise;

			float w = shape.y * thin * (1.0 - t * t);
			float bloom = 0.0;
			if (headed) {
				w = shape.y * 0.45 * thin;
				float h = smoothstep(0.72, 0.76, t);
				bloom = h;
				if (h > 0.0) {
					// 0 at the foot of the head, 1 at its tip.
					float ht = clamp((t - 0.75) / 0.25, 0.0, 1.0);
					w = head.y * thin * (1.0 - abs(ht * 2.0 - 1.0)) + shape.y * 0.25 * (1.0 - ht);
					if (head.x > 1.5) {
						// Blooms open upward: laid back rather than standing in line with the stalk.
						vec3 stem = vec3(lean.x * 0.56, 0.75, lean.y * 0.56) * height * rise;
						p = stem + vec3(out_dir.x, 0.75, out_dir.y) * (ht - 0.35) * head.y * 1.6 * thin;
						w = head.y * thin * (1.0 - abs(ht * 2.0 - 1.0));
					}
				}
			}
			// Half turned to the player, so no blade is lost edge on.
			vec2 to_player = normalize(feet.xz - local + vec2(0.001));
			vec2 across = vec2(-out_dir.y, out_dir.x);
			vec2 face = vec2(-to_player.y, to_player.x);
			across = normalize(mix(across, face * (dot(across, face) < 0.0 ? -1.0 : 1.0), 0.55));
			p.xz += across * side * w * step(0.001, height);
			p.y -= dot(n.xz, foot) / n.y + 0.03;
			at = vec3(local.x + foot.x, g, local.y + foot.y) + p;

			vec3 blade_n = normalize(vec3(-lean.x * t, 0.6, -lean.y * t) + vec3(across.x, 0.0, across.y) * side * 0.45);
			v_normal = normalize(mix(n, blade_n, 0.5 * (1.0 - smoothstep(20.0, 60.0, dist))));

			float m = layer_metres[layer];
			vec3 soil = textureLod(ground_albedo, vec3((local + tex_offset) / m, float(layer_slot[layer])), 5.0).rgb * layer_tint[layer].rgb;
			soil *= 0.86 + 0.28 * (world_vnoise(xz / 61.0) * 0.65 + world_vnoise(xz / 9.0) * 0.35);
			vec4 tip = kind_tip[kind];
			vec3 green = mix(soil * 1.5, tip.rgb, tip.a) * mix(0.82, 1.2, rc) * mix(0.9, 1.1, roll.g);
			green = mix(green, vec3(0.8, 0.85, 0.9), snow * 0.4);
			// Dark and earthy at the foot; far off the foot is all the shading there is.
			vec3 low = soil * mix(0.55, 0.9, smoothstep(12.0, 50.0, dist));
			v_col = mix(low, green, smoothstep(0.0, 0.85, t));
			v_col = mix(v_col, soil, smoothstep(reach * 0.45, reach * 0.95, dist) * 0.75);
			vec3 flower = mix(kind_head_a[kind].rgb, kind_head_b[kind].rgb, head.x > 1.5 ? step(0.5, rb) : rc);
			v_col = mix(v_col, flower * mix(0.85, 1.1, roll.g), bloom);
		}
	}
	// Tiles are never turned or scaled, so model space is world space less the origin.
	VERTEX = at - origin;
	NORMAL = v_normal;
}

void fragment() {
	ALBEDO = v_col;
	// The blade's own normal on both faces.
	NORMAL = normalize((VIEW_MATRIX * vec4(v_normal, 0.0)).xyz);
	BACKLIGHT = v_col * v_t * 0.55;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}
