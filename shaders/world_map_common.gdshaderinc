// World Map screen: the campaign world's coarse ground and water heights,
// sampled bilinearly from the same data/world maps WorldData loads. Map space:
// one unit per map pixel, the map's centre at the origin, heights scaled by
// map_exag / map_mpp so the relief reads from above.

uniform sampler2D map_height : filter_linear, repeat_enable;
uniform sampler2D map_water : filter_linear, repeat_enable;
uniform sampler2D map_surface : filter_nearest, repeat_enable;
uniform vec2 map_px = vec2(4000.0, 2000.0);
uniform float map_mpp = 32.0;
uniform float map_exag = 2.5;

// Ground and water surface in metres at map pixel px.
float map_ground_m(vec2 px) {
	return textureLod(map_height, px / map_px, 0.0).r;
}

float map_water_m(vec2 px) {
	return max(textureLod(map_water, px / map_px, 0.0).r, 0.0);
}

float map_units(float metres) {
	return metres / map_mpp * map_exag;
}

float map_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth value noise, 0-1.
float map_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(map_hash(i), map_hash(i + vec2(1.0, 0.0)), f.x), mix(map_hash(i + vec2(0.0, 1.0)), map_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Secret land and the ponds on secret islands (tools/find_secret_islands.gd).
uniform sampler2D map_secret : filter_nearest, repeat_enable;

bool map_secret_at(vec2 px) {
	return textureLod(map_secret, px / map_px, 0.0).r > 0.5;
}

// Distance to the nearest road in map pixels, up to 4.25 (WorldRoads.save_mask).
uniform sampler2D map_roads : filter_linear, repeat_enable, hint_default_black;

float map_road_distance(vec2 px) {
	return (1.0 - textureLod(map_roads, px / map_px, 0.0).r) * 4.25;
}

// The painted map read raw (no sRGB conversion), for map_painted_water().
uniform sampler2D map_paint : filter_nearest, repeat_enable;

// True where the painted map shows water. Secret land (dry in the height data,
// painted as sea) reads as water: no trees, no relief. Same test as
// WorldMapView.painted_water_rgb().
bool map_painted_water(vec2 px) {
	vec3 c = textureLod(map_paint, px / map_px, 0.0).rgb;
	return c.b > c.r + 0.2 && c.b > c.g + 0.051;
}
