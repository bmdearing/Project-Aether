shader_type canvas_item;
// Where the open world's grass stands (WorldGrass): one texel a metre round the
// player, drawn again only when the player crosses a tile, so the many blade
// vertices of world_grass.gdshader read this instead of working it out each.
// r: ground height over `base_height`, g: share of tufts that grow, b: their height,
// a: ground layer + 32 along fresh water + 64 * snow (0-15).
render_mode unshaded, blend_disabled;

#include "res://shaders/world_height.gdshaderinc"
#include "res://shaders/world_water_level.gdshaderinc"

const int LAYERS = 24;
const int MAX_CLEAR = 40;

uniform vec2 field_at;       // local x, z of the first texel
uniform float base_height;
uniform float layer_cover[LAYERS];
uniform sampler2D road_index : filter_nearest, repeat_disable;
uniform sampler2D road_segments : filter_nearest, repeat_disable;
uniform bool has_roads = false;
uniform float road_half = 3.2;
// Bare spots (camps, dens, landmarks): local x, z, radius.
uniform vec4 clear_at[MAX_CLEAR];
uniform int clear_count = 0;

float road_gap(vec2 xz) {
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
		for (int at = max(id - 2, 0); at <= id; at++) {
			vec4 s = texelFetch(road_segments, ivec2(at % 1024, at / 1024), 0);
			vec2 ap = xz - s.xy;
			ap.x -= round(ap.x / (world_px.x * world_mpp)) * world_px.x * world_mpp;
			best = min(best, length(ap - s.zw * clamp(dot(ap, s.zw) / max(dot(s.zw, s.zw), 0.001), 0.0, 1.0)));
		}
	}
	return best - road_half;
}

void fragment() {
	vec2 local = field_at + floor(FRAGCOORD.xy);
	vec2 xz = local + world_offset;
	// The ground layer here, with the ragged border world_terrain gives it.
	vec2 jitter = vec2(world_vnoise(xz / 23.0), world_vnoise(xz / 23.0 + 17.3)) - 0.5;
	ivec2 px = ivec2(floor(world_pixel(xz + jitter * world_mpp * 1.4) + 0.5));
	int layer = int(texelFetch(world_surface, world_wrap(px), 0).r * 255.0 + 0.5);
	vec4 surf = world_surface_bilinear(xz);
	vec4 town = town_sample(xz);
	float farm = town_farm(town);
	if (farm > 0.35 + 0.3 * world_vnoise(xz / 3.0)) {
		layer = farm_layer;
	}
	// Fuller and thinner patches a few steps across.
	float patchy = world_vnoise(xz / 6.5) * 0.65 + world_vnoise(xz / 2.1 + 40.0) * 0.35;
	float cover = layer_cover[layer];
	cover *= smoothstep(0.0, 0.5, patchy + cover * 0.9 - 0.35);
	float snow = smoothstep(0.25, 0.6, surf.g + (world_vnoise(xz / 11.0) - 0.5) * 0.3);
	cover *= 1.0 - 0.9 * snow;
	// Grass keeps well back from streets, but grows right up to a cart track.
	cover *= 1.0 - mix(smoothstep(-9.0, -3.5, town.a + (patchy - 0.5) * 5.0), smoothstep(-1.6, -0.5, town.a + (patchy - 0.5) * 1.2), farm);
	float tall = mix(0.62, 1.3, world_vnoise(xz / 17.0 + 5.0)) * mix(1.0, 0.55, snow) * mix(1.0, 0.62, farm);
	for (int i = 0; i < clear_count; i++) {
		float r = distance(local, clear_at[i].xy) / clear_at[i].z;
		cover *= smoothstep(0.7, 1.05, r + (patchy - 0.5) * 0.35);
		tall *= mix(0.5, 1.0, smoothstep(0.9, 1.4, r));
	}
	for (int i = 0; i < pad_count; i++) {
		vec2 d = xz - pad_at[i].xy;
		d.x -= round(d.x / (world_px.x * world_mpp)) * world_px.x * world_mpp;
		cover *= smoothstep(pad_at[i].z - 1.0, pad_at[i].z + 3.0, length(d) + (patchy - 0.5) * 4.0);
	}
	if (has_roads) {
		// Short and thin along the verge.
		float verge = road_gap(xz) + (patchy - 0.5) * 1.4;
		cover *= smoothstep(-0.35, 0.7, verge);
		tall *= mix(0.4, 1.0, smoothstep(0.2, 2.6, verge));
	}
	float g = world_ground(xz);
	vec2 slope = vec2(world_ground(xz + vec2(1.0, 0.0)), world_ground(xz + vec2(0.0, 1.0))) - g;
	cover *= smoothstep(0.7, 0.8, 1.0 / sqrt(1.0 + dot(slope, slope)));
	float level = water_level(xz);
	float dry = g - level;
	bool fresh = level > 0.05;
	// Rushes stand along fresh water and a little way in; the tide line stays bare.
	bool rush = fresh && dry < 0.45 + (patchy - 0.5) * 0.7;
	if (rush) {
		cover = min(cover, 0.6) * step(-0.45, dry);
	} else {
		cover *= step(fresh ? 0.12 : 1.3, dry);
	}
	COLOR = vec4(g - base_height, cover, tall, float(layer) + (rush ? 32.0 : 0.0) + 64.0 * floor(snow * 15.0 + 0.5));
}
