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
