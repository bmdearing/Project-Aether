// Campaign world ground height, the same function as WorldData.ground_at():
// a cubic B-spline over the height map plus value-noise detail scaled by the
// surface map's blue channel. Change both together.

uniform sampler2D world_height : filter_nearest, repeat_disable;
uniform sampler2D world_surface : filter_nearest, repeat_disable;
uniform vec2 world_px = vec2(4000.0, 2000.0);
uniform float world_mpp = 32.0;
// Floating origin: world position = local position + world_offset. tex_offset is
// world_offset wrapped to a whole number of every sheet size, for texture UVs.
uniform vec2 world_offset;
uniform vec2 tex_offset;
// Levelled ground near the camera (WorldData.pads, picked by WorldClipmap):
// x, z, flat radius, easing width; its height and its slope.
const int MAX_PADS = 16;
uniform int pad_count = 0;
uniform vec4 pad_at[MAX_PADS];
uniform float pad_height[MAX_PADS];
uniform vec2 pad_slope[MAX_PADS];

// The nearest town's worked ground (TownGround): one texel a metre from town_at.
// r: height, g: how much it replaces the land, b: metres inside the carriageway
// edge, a: metres inside the paved edge.
uniform sampler2D town_ground : filter_nearest, repeat_disable;
uniform vec2 town_at;
uniform ivec2 town_size = ivec2(0);

ivec2 world_wrap(ivec2 p) {
	int w = int(world_px.x);
	// Not %: on a negative number its result is undefined, and west of the seam they are.
	return ivec2(p.x - w * int(floor(float(p.x) / float(w))), clamp(p.y, 0, int(world_px.y) - 1));
}

float world_hf(ivec2 p) {
	return texelFetch(world_height, world_wrap(p), 0).r;
}

vec4 world_bspline(float t) {
	float t2 = t * t;
	float t3 = t2 * t;
	float it = 1.0 - t;
	return vec4(it * it * it, 3.0 * t3 - 6.0 * t2 + 4.0, -3.0 * t3 + 3.0 * t2 + 3.0 * t + 1.0, t3) / 6.0;
}

vec2 world_pixel(vec2 xz) {
	return xz / world_mpp + world_px * 0.5 - 0.5;
}

float world_base(vec2 xz) {
	vec2 uv = world_pixel(xz);
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	vec4 wx = world_bspline(t.x);
	vec4 wy = world_bspline(t.y);
	float total = 0.0;
	for (int j = 0; j < 4; j++) {
		float row = wx.x * world_hf(ii + ivec2(-1, j - 1)) + wx.y * world_hf(ii + ivec2(0, j - 1))
				+ wx.z * world_hf(ii + ivec2(1, j - 1)) + wx.w * world_hf(ii + ivec2(2, j - 1));
		total += wy[j] * row;
	}
	return total;
}

float world_hash(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h) / 4294967295.0;
}

float world_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 ii = ivec2(i);
	float a = mix(world_hash(ii), world_hash(ii + ivec2(1, 0)), f.x);
	float b = mix(world_hash(ii + ivec2(0, 1)), world_hash(ii + ivec2(1, 1)), f.x);
	return mix(a, b, f.y);
}

// Bilinear read of one surface channel (0-1).
vec4 world_surface_bilinear(vec2 xz) {
	vec2 uv = world_pixel(xz);
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	vec4 a = mix(texelFetch(world_surface, world_wrap(ii), 0), texelFetch(world_surface, world_wrap(ii + ivec2(1, 0)), 0), t.x);
	vec4 b = mix(texelFetch(world_surface, world_wrap(ii + ivec2(0, 1)), 0), texelFetch(world_surface, world_wrap(ii + ivec2(1, 1)), 0), t.x);
	return mix(a, b, t.y);
}

float world_detail(vec2 xz) {
	float amp = world_surface_bilinear(xz).b;
	if (amp <= 0.0) {
		return 0.0;
	}
	float n = (world_vnoise(xz / 400.0) * 2.0 - 1.0) * 18.0;
	n += (world_vnoise(xz / 128.0) * 2.0 - 1.0) * 6.0;
	n += (world_vnoise(xz / 48.0) * 2.0 - 1.0) * 3.0;
	n += (world_vnoise(xz / 16.0) * 2.0 - 1.0) * 1.0;
	n += (world_vnoise(xz / 5.0) * 2.0 - 1.0) * 0.25;
	return n * amp;
}

// The ground layer farmland round a town wears, whatever the land there is.
uniform int farm_layer = 0;

vec4 town_sample(vec2 xz) {
	vec2 p = xz - town_at;
	float w = world_px.x * world_mpp;
	p.x -= round((p.x - float(town_size.x) * 0.5) / w) * w;
	if (town_size.x == 0 || p.x < 0.0 || p.y < 0.0 || p.x >= float(town_size.x - 1) || p.y >= float(town_size.y - 1)) {
		return vec4(0.0, 0.0, -9.0, -9.0);
	}
	ivec2 i = ivec2(floor(p));
	vec2 t = p - vec2(i);
	return mix(mix(texelFetch(town_ground, i, 0), texelFetch(town_ground, i + ivec2(1, 0), 0), t.x),
			mix(texelFetch(town_ground, i + ivec2(0, 1), 0), texelFetch(town_ground, i + ivec2(1, 1), 0), t.x), t.y);
}

// 0-1: watered farmland, which TownGround marks by a carriageway more than 9 m off.
float town_farm(vec4 town) {
	return 1.0 - smoothstep(-18.0, -11.0, town.b);
}

float world_ground(vec2 xz) {
	float g = world_base(xz) + world_detail(xz);
	float w = world_px.x * world_mpp;
	for (int i = 0; i < pad_count; i++) {
		vec2 d = xz - pad_at[i].xy;
		d.x -= round(d.x / w) * w;
		float r = length(d);
		if (r < pad_at[i].z + pad_at[i].w) {
			g = mix(pad_height[i] + dot(d, pad_slope[i]), g, smoothstep(pad_at[i].z, pad_at[i].z + pad_at[i].w, r));
		}
	}
	vec4 town = town_sample(xz);
	return mix(g, town.r, town.g);
}
